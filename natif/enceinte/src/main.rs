#![cfg_attr(windows, windows_subsystem = "windows")]
//! L'enceinte AirPlay de « Chez toi ». Un programme a part : le jeu le lance avec un port local et un mot de passe, et il s'arrete des que le jeu ferme la ligne.
//!
//! Chaque message sur la ligne : un octet de genre, quatre octets de longueur (petit-boutiste), le contenu.
//!   enceinte -> jeu : `P` son de ce PC, `R` son d'un ami (f32 stereo 48 kHz) ; `O` le meme son, serre, pour les amis ; `M` morceau (texte JSON) ; `A` pochette ; `E` etat (texte JSON)
//!   jeu -> enceinte : `N` nom et adresse (`nom\nmac`) : se montrer ; `X` ne plus se montrer ; `D` son serre venu d'un ami ; `Z` oublier l'ami ; `C` commande au telephone
use opus::{Application, Bitrate, Channels, Decoder, Encoder};
use shairplay::{AudioFormat, AudioHandler, AudioSession, RaopServer, RemoteCommand, RemoteControl, ShairplayError, TrackMetadata};
use std::io::{Read, Write};
use std::net::TcpStream;
use std::sync::atomic::{AtomicU32, AtomicU64, Ordering};
use std::sync::mpsc::{Receiver, SyncSender, TrySendError, sync_channel};
use std::sync::{Arc, Mutex};

const HZ: u32 = 48_000;
const TRAME: usize = 960; // 20 ms
const PAR_PAQUET: usize = 3; // 60 ms par envoi aux amis
const MAXI: usize = 1 << 20;

/// La file vers le jeu. Pleine (le jeu est fige), le son est jete, jamais le reste.
#[derive(Clone)]
struct Ligne(SyncSender<(u8, Vec<u8>)>);
impl Ligne {
    fn son(&self, g: u8, b: Vec<u8>) {
        if let Err(TrySendError::Disconnected(_)) = self.0.try_send((g, b)) { std::process::exit(0) }
    }
    fn dire(&self, g: u8, b: Vec<u8>) {
        if self.0.send((g, b)).is_err() { std::process::exit(0) }
    }
    fn etat(&self, quoi: &str, detail: &str) { self.dire(b'E', format!("{{\"etat\":{},\"detail\":{}}}", texte(quoi), texte(detail)).into_bytes()) }
}

/// Un texte JSON.
fn texte(s: &str) -> String {
    let mut o = String::with_capacity(s.len() + 2);
    o.push('"');
    for c in s.chars() {
        match c {
            '"' => o.push_str("\\\""),
            '\\' => o.push_str("\\\\"),
            c if (c as u32) < 32 => o.push(' '),
            c => o.push(c),
        }
    }
    o.push('"');
    o
}

fn octets(x: &[f32]) -> Vec<u8> { x.iter().flat_map(|v| v.to_le_bytes()).collect() }

/// Le volume du telephone : 0 dB en haut, -30 dB en bas, -144 muet.
fn gain(db: f32) -> f32 { if db <= -100. || !db.is_finite() { 0. } else { 10f32.powf(db.clamp(-30., 0.) / 20.) } }

struct Commun {
    ligne: Ligne,
    volume: AtomicU32,
    seance: AtomicU64, // la derniere seance ouverte : deux telephones ne jouent pas ensemble
    numero: AtomicU32,
    telecommande: Mutex<Option<Arc<dyn RemoteControl>>>,
}
struct Oreille(Arc<Commun>);

impl AudioHandler for Oreille {
    fn audio_init(&self, f: AudioFormat) -> Box<dyn AudioSession> {
        let moi = self.0.seance.fetch_add(1, Ordering::SeqCst) + 1;
        self.0.ligne.etat("joue", "");
        let serre = Mutex::new(Encoder::new(HZ, Channels::Stereo, Application::Audio).and_then(|mut e| { e.set_bitrate(Bitrate::Bits(128_000))?; Ok(e) }).ok());
        Box::new(Seance { c: self.0.clone(), moi, voies: f.channels.max(1) as usize, serre, reste: Vec::with_capacity(TRAME * 4), paquet: vec![], n: 0, g: gain(f32::from_bits(self.0.volume.load(Ordering::Relaxed))) })
    }
    fn on_volume(&self, v: f32) { self.0.volume.store(v.to_bits(), Ordering::Relaxed) }
    fn on_metadata(&self, m: &TrackMetadata) {
        let t = |s: &Option<String>| texte(s.as_deref().unwrap_or(""));
        self.0.ligne.dire(b'M', format!("{{\"titre\":{},\"artiste\":{},\"album\":{}}}", t(&m.title), t(&m.artist), t(&m.album)).into_bytes());
    }
    fn on_coverart(&self, c: &[u8]) { if c.len() < MAXI { self.0.ligne.dire(b'A', c.to_vec()) } }
    fn on_progress(&self, debut: u32, ici: u32, fin: u32) {
        let s = |a: u32, b: u32| b.wrapping_sub(a) as f64 / 44_100.;
        self.0.ligne.dire(b'M', format!("{{\"pos\":{:.2},\"duree\":{:.2}}}", s(debut, ici), s(debut, fin)).into_bytes());
    }
    fn on_remote_control(&self, r: Arc<dyn RemoteControl>) { *self.0.telecommande.lock().unwrap() = Some(r) }
    fn on_client_disconnected(&self, _: &str) { self.0.ligne.etat("parti", "") }
    fn on_error(&self, e: &ShairplayError) { self.0.ligne.etat("erreur", &e.to_string()) }
}

struct Seance { c: Arc<Commun>, moi: u64, voies: usize, serre: Mutex<Option<Encoder>>, reste: Vec<f32>, paquet: Vec<u8>, n: usize, g: f32 }

impl AudioSession for Seance {
    fn audio_process(&mut self, x: &[f32]) {
        if self.c.seance.load(Ordering::SeqCst) != self.moi { return }
        let but = gain(f32::from_bits(self.c.volume.load(Ordering::Relaxed)));
        for t in x.chunks_exact(self.voies) {
            self.g += (but - self.g) * 0.002; // sans claquement quand le volume bouge
            self.reste.push(t[0] * self.g);
            self.reste.push(t[if self.voies > 1 { 1 } else { 0 }] * self.g);
        }
        while self.reste.len() >= TRAME * 2 {
            let t: Vec<f32> = self.reste.drain(..TRAME * 2).collect();
            self.c.ligne.son(b'P', octets(&t));
            let Some(e) = self.serre.get_mut().ok().and_then(|e| e.as_mut()) else { continue };
            if self.n == 0 { self.paquet = (self.c.numero.fetch_add(1, Ordering::Relaxed) as u16).to_le_bytes().to_vec() }
            let b = e.encode_vec_float(&t, 1275).unwrap_or_default();
            self.paquet.extend((b.len() as u16).to_le_bytes());
            self.paquet.extend(b);
            self.n += 1;
            if self.n == PAR_PAQUET { self.n = 0; self.c.ligne.son(b'O', std::mem::take(&mut self.paquet)) }
        }
    }
    fn audio_flush(&mut self) { self.reste.clear(); self.c.ligne.etat("vide", "") }
}
impl Drop for Seance {
    fn drop(&mut self) { if self.c.seance.load(Ordering::SeqCst) == self.moi { self.c.ligne.etat("arret", "") } }
}

/// Le son d'un ami. Un paquet perdu est remplace par ce que l'oreille attendait.
struct Ami { d: Decoder, n: Option<u16> }
impl Ami {
    fn lire(&mut self, b: &[u8]) -> Option<Vec<f32>> {
        let n = u16::from_le_bytes(b.get(..2)?.try_into().ok()?);
        let trou = self.n.map_or(0, |a| n.wrapping_sub(a).wrapping_sub(1));
        if trou > 32_768 { return None } // arrive trop tard
        let mut o = Vec::with_capacity(TRAME * 2 * PAR_PAQUET);
        let mut t = [0f32; TRAME * 2];
        for _ in 0..(trou.min(4) as usize * PAR_PAQUET) { if let Ok(k) = self.d.decode_float(&[], &mut t, false) { o.extend(&t[..k * 2]) } }
        self.n = Some(n);
        let mut i = 2;
        for _ in 0..PAR_PAQUET {
            let l = u16::from_le_bytes(b.get(i..i + 2)?.try_into().ok()?) as usize;
            let q = b.get(i + 2..i + 2 + l)?;
            i += 2 + l;
            if let Ok(k) = self.d.decode_float(q, &mut t, false) { o.extend(&t[..k * 2]) }
        }
        Some(o)
    }
}

fn envoyer(mut s: TcpStream, r: Receiver<(u8, Vec<u8>)>) {
    for (g, b) in r {
        let mut m = Vec::with_capacity(b.len() + 5);
        m.push(g);
        m.extend((b.len() as u32).to_le_bytes());
        m.extend(b);
        if s.write_all(&m).is_err() { break }
    }
    std::process::exit(0)
}

fn mac(s: &str) -> Vec<u8> {
    let v: Vec<u8> = s.split(':').filter_map(|x| u8::from_str_radix(x, 16).ok()).collect();
    if v.len() == 6 { v } else { vec![0x02, 0x43, 0x68, 0x65, 0x7a, 0x31] }
}

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let (Some(port), Some(mot)) = (a.get(1).and_then(|p| p.parse::<u16>().ok()), a.get(2)) else { return };
    let Ok(mut s) = TcpStream::connect(("127.0.0.1", port)) else { return };
    let _ = s.set_nodelay(true);
    if s.write_all(mot.as_bytes()).is_err() { return }
    let (tx, rx) = sync_channel(256);
    let Ok(ecrit) = s.try_clone() else { return };
    std::thread::spawn(move || envoyer(ecrit, rx));
    let ligne = Ligne(tx);
    let Ok(moteur) = tokio::runtime::Builder::new_multi_thread().worker_threads(2).enable_all().build() else { return };
    let commun = Arc::new(Commun { ligne: ligne.clone(), volume: AtomicU32::new(0f32.to_bits()), seance: AtomicU64::new(0), numero: AtomicU32::new(0), telecommande: Mutex::new(None) });
    let mut serveur: Option<RaopServer> = None;
    let mut ami: Option<Ami> = None;
    let mut tete = [0u8; 5];
    while s.read_exact(&mut tete).is_ok() {
        let l = u32::from_le_bytes([tete[1], tete[2], tete[3], tete[4]]) as usize;
        if l > MAXI { break }
        let mut b = vec![0u8; l];
        if s.read_exact(&mut b).is_err() { break }
        match tete[0] {
            b'N' => {
                if let Some(mut v) = serveur.take() { moteur.block_on(v.stop()) }
                let t = String::from_utf8_lossy(&b).into_owned();
                let (nom, m) = t.split_once('\n').unwrap_or((&t, ""));
                let nom: String = nom.chars().filter(|c| !c.is_control() && *c != '@').take(40).collect();
                let neuf = (5000..5010u16).chain([0]).find_map(|p| {
                    let mut v = RaopServer::builder().name(nom.clone()).hwaddr(mac(m)).port(p).max_clients(4).output_sample_rate(HZ).output_max_channels(2).build(Arc::new(Oreille(commun.clone()))).ok()?;
                    moteur.block_on(v.start()).ok()?;
                    Some(v)
                });
                match neuf { Some(v) => { serveur = Some(v); ligne.etat("visible", &nom) } None => ligne.etat("refus", "") }
            }
            b'X' => if let Some(mut v) = serveur.take() { moteur.block_on(v.stop()); ligne.etat("cache", "") },
            b'D' => {
                if ami.is_none() { ami = Decoder::new(HZ, Channels::Stereo).ok().map(|d| Ami { d, n: None }) }
                if let Some(o) = ami.as_mut().and_then(|m| m.lire(&b)) { ligne.son(b'R', octets(&o)) }
            }
            b'Z' => ami = None,
            b'C' => {
                let c = match b.as_slice() { b"suivant" => RemoteCommand::NextTrack, b"precedent" => RemoteCommand::PreviousTrack, b"pause" => RemoteCommand::Pause, b"lecture" => RemoteCommand::Play, _ => continue };
                let r = commun.telecommande.lock().unwrap().clone();
                if let Some(r) = r { std::thread::spawn(move || { let _ = r.send_command(c); }); }
            }
            _ => {}
        }
    }
    if let Some(mut v) = serveur.take() { let _ = moteur.block_on(async { tokio::time::timeout(std::time::Duration::from_secs(1), v.stop()).await }); }
    std::process::exit(0)
}

#[cfg(test)]
mod essais {
    use super::*;
    #[test]
    fn un_ami_entend_meme_avec_un_paquet_perdu() {
        let mut e = Encoder::new(HZ, Channels::Stereo, Application::Audio).unwrap();
        let mut a = Ami { d: Decoder::new(HZ, Channels::Stereo).unwrap(), n: None };
        let mut tot = 0;
        for n in 65_530u32..65_550 {
            let mut p = (n as u16).to_le_bytes().to_vec();
            for k in 0..3 {
                let t: Vec<f32> = (0..TRAME * 2).map(|i| ((n as usize * 3 + k) * TRAME + i / 2) as f32 * 0.0576).map(|x| x.sin() * 0.5).collect();
                let b = e.encode_vec_float(&t, 1275).unwrap();
                p.extend((b.len() as u16).to_le_bytes());
                p.extend(b);
            }
            if n == 65_538 { continue } // perdu en route
            let o = a.lire(&p).unwrap();
            tot += o.len();
            if n > 65_532 { let r = (o.iter().map(|v| v * v).sum::<f32>() / o.len() as f32).sqrt(); assert!(r > 0.2, "trop faible : {r}") }
        }
        assert_eq!(tot, 20 * 3 * TRAME * 2);
        assert!(a.lire(&[1]).is_none() && a.lire(&[200, 0, 255, 255, 1]).is_none());
    }
    #[test]
    fn textes_et_volume() {
        assert_eq!(texte("a\"b\\c\n"), "\"a\\\"b\\\\c \"");
        assert_eq!(gain(-144.), 0.);
        assert!((gain(0.) - 1.).abs() < 1e-6 && gain(-30.) > 0.03);
        assert_eq!(mac("02:00:00:00:00:0a"), vec![2, 0, 0, 0, 0, 10]);
        assert_eq!(mac("bof").len(), 6);
    }
}
