class_name Navigateur extends Node
## Un vrai navigateur, cache derriere le jeu, dont l'image arrive sur l'ecran du salon et dont le son est place dans la piece. C'est celui du PC (Edge, Chrome, Brave), avec un profil a part : ni les mots de passe ni les onglets du joueur.
## Tout passe par un fil a lui : le jeu ne fait que poser l'image. Rien n'est enregistre, rien n'est renvoye aux amis : chacun recoit la video de son site.
static var lance := -99999   # quand la fenetre cachee s'est ouverte : si elle prend le clavier au jeu, il le reprend
const L := 1280; const H := 720
var texture: ImageTexture = null; var etat := {}; var pret := false; var erreur := ""; var images := 0; var regarde := true   # regarde : quelqu'un voit l'ecran, sinon on ne demande plus d'image
var moyenne := Color.BLACK; var _my := Color.BLACK; var _fil: Thread = null; var _m := Mutex.new(); var _envois: Array[String] = []; var _im: Image = null; var _et := {}; var _err := ""; var _pr := false; var _tour := 0; var _avant: Thread = null; var _base := ""; var _n := 100; var _pid := -1; var _adr := "about:blank"; var _dossier := ""
static func trouver() -> String:
	var t := OS.get_environment("CHEZTOI_NAVIGATEUR"); if t != "": return t if FileAccess.file_exists(t) else ""
	var l: Array[String] = []
	if OS.get_name() == "Windows":
		for v: String in ["ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA"]:
			var r := OS.get_environment(v).replace("\\", "/"); if r != "": l.append_array([r + "/Microsoft/Edge/Application/msedge.exe", r + "/Google/Chrome/Application/chrome.exe", r + "/BraveSoftware/Brave-Browser/Application/brave.exe"])
		l.sort_custom(func(a: String, b: String) -> bool: return a.contains("msedge") and not b.contains("msedge"))
	else: l = ["/usr/bin/microsoft-edge", "/usr/bin/google-chrome", "/usr/bin/chromium", "/usr/bin/chromium-browser", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"]
	for p in l: if FileAccess.file_exists(p): return p
	return ""
static func adresse(t: String) -> String:   # une adresse de site, et rien d'autre : ni fichier du PC, ni appareil de la maison
	var u := t.strip_edges().get_slice("\n", 0).strip_edges(); if u.length() > 1500 or u.length() < 4 or u.contains(" "): return ""
	if not u.contains("://"): u = "https://" + u
	if not (u.begins_with("https://") or u.begins_with("http://")): return ""
	var h := u.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0).get_slice("#", 0); if h.contains("@") or h.contains("\\") or h.contains("[") or h.contains("%"): return ""
	h = h.get_slice(":", 0).to_lower(); if OS.get_environment("CHEZTOI_ESSAI") != "" and h == "127.0.0.1": return u
	if not h.contains(".") or h.ends_with(".") or h.ends_with(".local") or h.ends_with(".lan") or h.ends_with(".home") or h.ends_with(".internal") or h.ends_with("localhost") or not h.get_slice(".", h.get_slice_count(".") - 1).is_valid_ascii_identifier(): return ""   # la derniere partie est un vrai domaine : jamais un nombre
	for c in u: if c.unicode_at(0) < 33 or c in ["\"", "<", ">", "`"]: return ""
	return u
func ouvrir(url: String) -> void:
	_adr = url; if _fil != null: aller(url); return
	var p := trouver(); if p == "": erreur = "Aucun navigateur trouvé sur ce PC. Edge, Chrome ou Brave suffit."; return
	erreur = ""; _base = OS.get_user_data_dir(); _m.lock(); _err = ""; _im = null; _et = {}; _pr = false; _envois.clear(); _m.unlock(); _tour += 1; _fil = Thread.new(); _fil.start(_vivre.bind(p, url, _tour, _avant)); _avant = null
func fermer() -> void:   # sans attendre : le fil dit au revoir au navigateur de son cote
	if _fil == null: return
	_m.lock(); _tour += 1; _m.unlock(); _avant = _fil; _fil = null; pret = false; etat = {}; texture = null; images = 0
func _exit_tree() -> void: fermer(); if _avant != null: _avant.wait_to_finish(); _avant = null
func _process(_dt: float) -> void:
	if _fil == null: return
	_m.lock(); var im := _im; _im = null; etat = _et; pret = _pr; moyenne = _my; var er := _err; _m.unlock()
	if er != "" and erreur == "": erreur = er; fermer(); return
	if im != null:
		images += 1; if texture == null or texture.get_size() != Vector2(im.get_size()): texture = ImageTexture.create_from_image(im)
		else: texture.update(im)

# ------------------------------------------------------------------ ce qu'on lui demande
func _dire(methode: String, p := {}) -> void: _m.lock(); _n += 1; _envois.append(JSON.stringify({"id": _n, "method": methode, "params": p})); _m.unlock()
func js(t: String) -> void: _dire("Runtime.evaluate", {"expression": t, "userGesture": true, "silent": true})
func aller(url: String) -> void: _adr = url; _dire("Page.navigate", {"url": url})
func lire(oui: bool) -> void: js("window.__ct&&__ct.lire(%s)" % ("true" if oui else "false"))
func placer(t: float) -> void: js("window.__ct&&__ct.placer(%.2f)" % t)
func son(gain: float, cote: float, coupe: float) -> void: js("window.__ct&&__ct.son(%.3f,%.3f,%.0f)" % [gain, cote, coupe])
func plein(oui: bool) -> void: js("window.__ct&&__ct.cadrer(%s)" % ("true" if oui else "false"))
func souris(genre: String, uv: Vector2, bouton := "none", delta := 0.) -> void:
	var p := {"type": genre, "x": uv.x * L, "y": uv.y * H, "button": bouton, "clickCount": 1 if bouton != "none" else 0}; if genre == "mouseWheel": p.deltaX = 0; p.deltaY = delta
	_dire("Input.dispatchMouseEvent", p)
func touche(e: InputEventKey) -> void:
	var T := {KEY_ENTER: ["Enter", 13, "\r"], KEY_KP_ENTER: ["Enter", 13, "\r"], KEY_BACKSPACE: ["Backspace", 8, ""], KEY_DELETE: ["Delete", 46, ""], KEY_LEFT: ["ArrowLeft", 37, ""], KEY_RIGHT: ["ArrowRight", 39, ""], KEY_UP: ["ArrowUp", 38, ""], KEY_DOWN: ["ArrowDown", 40, ""], KEY_TAB: ["Tab", 9, ""], KEY_HOME: ["Home", 36, ""], KEY_END: ["End", 35, ""]}
	if T.has(e.keycode):
		var t: Array = T[e.keycode]; var p := {"type": "keyDown", "key": t[0], "code": t[0], "windowsVirtualKeyCode": t[1]}; if t[2] != "": p.text = t[2]
		_dire("Input.dispatchKeyEvent", p); var q := p.duplicate(); q.type = "keyUp"; q.erase("text"); _dire("Input.dispatchKeyEvent", q)
	elif e.ctrl_pressed and e.keycode == KEY_V: _dire("Input.insertText", {"text": DisplayServer.clipboard_get().left(400)})
	elif e.unicode >= 32: _dire("Input.insertText", {"text": char(e.unicode)})

# ------------------------------------------------------------------ dans la page : trouver la video, la mettre en grand, passer le son par la piece
const PAGE := """(()=>{if(window.__ct||window.top!==window)return;const C=window.__ct={g:1,p:0,c:20000,plein:1,bat:Date.now()};
const css=()=>{if(document.getElementById('__ct_s')||!document.head)return;const s=document.createElement('style');s.id='__ct_s';s.textContent='.__ct_p{position:fixed!important;inset:0!important;width:100vw!important;height:100vh!important;max-width:none!important;max-height:none!important;margin:0!important;z-index:2147483647!important;background:#000!important}.__ct_p video,video.__ct_p{width:100%!important;height:100%!important;left:0!important;top:0!important;object-fit:contain!important}.__ct_a{transform:none!important;filter:none!important;contain:none!important;perspective:none!important;will-change:auto!important;z-index:2147483646!important;clip-path:none!important}html.__ct_h,html.__ct_h body{overflow:hidden!important}';document.head.append(s)};
const yt=/(^|\\.)youtube(-nocookie)?\\.com$/.test(location.hostname);
C.video=()=>{let m=null,s=0;for(const v of document.querySelectorAll('video')){const r=v.getBoundingClientRect(),a=(r.width*r.height+1)*(v.readyState>1?4:1)*(v.paused?1:2);if(a>s){m=v;s=a}}if(m&&yt&&!/^\\/(watch|live|embed|shorts)/.test(location.pathname))return null;return m};
C.nu=()=>{document.querySelectorAll('.__ct_p').forEach(e=>e.classList.remove('__ct_p'));document.querySelectorAll('.__ct_a').forEach(e=>e.classList.remove('__ct_a'));document.documentElement.classList.remove('__ct_h')};
C.mettre=v=>{css();const b=v&&(v.closest('.html5-video-player')||v);const r=v&&v.readyState>0&&C.plein;if(!r){if(document.querySelector('.__ct_p'))C.nu();return}if(b.classList.contains('__ct_p'))return;C.nu();b.classList.add('__ct_p');document.documentElement.classList.add('__ct_h');for(let e=b.parentElement;e&&e!==document.body;e=e.parentElement)e.classList.add('__ct_a');window.dispatchEvent(new Event('resize'))};
C.cadrer=o=>{C.plein=o?1:0;C.mettre(C.video())};
const f=function(){C.cadrer(!C.plein);return Promise.resolve()};for(const n of['requestFullscreen','webkitRequestFullscreen','webkitRequestFullScreen'])if(Element.prototype[n])Element.prototype[n]=f;
C.brancher=v=>{if(v.__ct)return;let ici=true;try{const u=new URL(v.currentSrc,location.href);ici=u.protocol==='blob:'||u.origin===location.origin||!!v.crossOrigin}catch{}if(!v.currentSrc)return;if(!ici){v.__ct={};return}
try{const x=C.x||(C.x=new AudioContext({latencyHint:'playback'})),s=x.createMediaElementSource(v),r=x.createDelay(.5),l=x.createBiquadFilter(),p=x.createStereoPanner(),g=x.createGain();r.delayTime.value=.07;l.type='lowpass';l.frequency.value=C.c;g.gain.value=C.g;p.pan.value=C.p;s.connect(r).connect(l).connect(p).connect(g).connect(x.destination);v.__ct={l,p,g}}catch{v.__ct={}}};
C.son=(g,p,c)=>{C.g=g;C.p=p;C.c=c;C.bat=Date.now();const v=C.video();if(!v||!v.__ct)return;if(v.__ct.g){const t=C.x.currentTime;v.__ct.g.gain.setTargetAtTime(g,t,.06);v.__ct.p.pan.setTargetAtTime(p,t,.06);v.__ct.l.frequency.setTargetAtTime(c,t,.06);if(v.volume<1&&!yt)v.volume=1}else v.volume=Math.min(1,g)};
C.lire=o=>{const v=C.video();if(!v)return;if(o){v.muted=false;v.play().catch(()=>{});C.x&&C.x.resume()}else v.pause()};
C.placer=t=>{const v=C.video();if(v&&isFinite(v.duration))v.currentTime=Math.max(0,Math.min(t,v.duration-.5))};
C.etat=()=>{C.bat=Date.now();const v=C.video();if(v){C.mettre(v);C.brancher(v);if(C.x&&C.x.state==='suspended')C.x.resume()}else C.nu();const a=document.activeElement,e=!!a&&(a.isContentEditable||/^(INPUT|TEXTAREA)$/.test(a.tagName)&&!/^(button|checkbox|radio|submit|range)$/.test(a.type||''));
return JSON.stringify({u:location.href,n:document.title.replace(/^\\(\\d+\\) /,'').replace(/ - YouTube$/,'').slice(0,90),e,p:C.plein,s:v?(v.__ct&&v.__ct.g?1:0):-1,v:v&&v.readyState>0?{t:v.currentTime,d:isFinite(v.duration)?v.duration:0,p:v.paused,a:v.readyState<3,b:!!document.querySelector('.ad-showing'),f:v.ended}:null})};
setInterval(()=>{if(Date.now()-C.bat>9000){const v=C.video();if(v)v.pause()}},2000)})()"""

# ------------------------------------------------------------------ le fil : lance le navigateur, lui parle, dechiffre les images
func _noter(n: int, quoi: String, v: Variant) -> void:   # un fil dont le tour est passe ne change plus rien
	_m.lock(); if n == _tour: set(quoi, v)
	_m.unlock()
func _rate(t: String, n: int) -> void: _noter(n, "_err", t)
func _finir(n: int) -> bool: _m.lock(); var f := n != _tour; _m.unlock(); return f
func _joindre(ws: WebSocketPeer, attente: int, n: int, pid := 0) -> bool:   # l'adresse que le navigateur a ecrite dans son dossier
	var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < attente and not _finir(n):
		if pid > 0 and not OS.is_process_running(pid): return false
		var l := FileAccess.get_file_as_string(_dossier + "/DevToolsActivePort").split("\n") if FileAccess.file_exists(_dossier + "/DevToolsActivePort") else PackedStringArray()
		if l.size() >= 2 and l[0].is_valid_int():
			ws.close(); ws.inbound_buffer_size = 6 << 20; ws.outbound_buffer_size = 1 << 20; ws.max_queued_packets = 512
			if ws.connect_to_url("ws://127.0.0.1:%d%s" % [int(l[0]), l[1].strip_edges()]) == OK:
				var t1 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t1 < 2500:
					ws.poll(); if ws.get_ready_state() == WebSocketPeer.STATE_OPEN: return true
					if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED: break
					OS.delay_msec(10)
		OS.delay_msec(60)
	return false
func _au_revoir(ws: WebSocketPeer, attente: int) -> void:
	ws.send_text(JSON.stringify({"id": 99, "method": "Browser.close"})); var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < attente and ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.poll(); OS.delay_msec(10)
func _battre() -> void: var f := FileAccess.open(_dossier + "/jeu", FileAccess.WRITE); if f != null: f.store_string(str(int(Time.get_unix_time_from_system())))   # ce profil sert a une partie ouverte
static func _site(u: String) -> String: var h := u.get_slice("://", 1).get_slice("/", 0).get_slice(":", 0).split("."); return ".".join(h.slice(maxi(h.size() - 2, 0)))
func _vivre(prog: String, url: String, tour: int, avant: Thread) -> void:
	if avant != null: avant.wait_to_finish()
	var ws := WebSocketPeer.new(); if _finir(tour): return
	for k in 4:   # deux jeux ouverts sur le meme PC : chacun son profil
		_dossier = _base + "/tele" + ("" if k == 0 else str(k + 1)); DirAccess.make_dir_recursive_absolute(_dossier)
		if not FileAccess.file_exists(_dossier + "/jeu") or absi(int(Time.get_unix_time_from_system()) - FileAccess.get_file_as_string(_dossier + "/jeu").to_int()) > 6: break
	_battre(); if FileAccess.file_exists(_dossier + "/DevToolsActivePort") and _joindre(ws, 300, tour): _au_revoir(ws, 2500); OS.delay_msec(400)   # reste d'une partie mal fermee
	for essai in 4:
		DirAccess.remove_absolute(_dossier + "/DevToolsActivePort")
		var a := PackedStringArray(["--user-data-dir=" + _dossier, "--remote-debugging-port=0", "--no-first-run", "--no-default-browser-check", "--hide-crash-restore-bubble", "--disable-session-crashed-bubble", "--disable-sync", "--disable-extensions", "--autoplay-policy=no-user-gesture-required", "--disable-background-timer-throttling", "--disable-backgrounding-occluded-windows", "--disable-renderer-backgrounding", "--disable-features=CalculateNativeWinOcclusion,HardwareMediaKeyHandling,MediaSessionService", "--window-size=%d,%d" % [L, H], "--window-position=-4000,-4000"])
		for x in OS.get_environment("CHEZTOI_NAV_ARGS").split(" ", false): a.append(x)
		a.append("--no-startup-window"); lance = Time.get_ticks_msec(); _pid = OS.create_process(prog, a)
		if _pid > 0 and _joindre(ws, 20000, tour, _pid): break
		var seul := _pid > 0 and not OS.is_process_running(_pid); if _pid > 0 and not seul: OS.kill(_pid)
		if _finir(tour): return
		if essai == 3 or not seul: _rate("Le navigateur ne répond pas. Rallume l'écran pour réessayer.", tour); return
		OS.delay_msec(700)   # il a rendu la main a un navigateur en train de se fermer : on recommence
	var ses := [""]; var cible := ""; var t_etat := 0; var t_im := 0; var film := false; var der := 0; var visible_ := false; var num := 1; var manque := false; var ack: Variant = null; var ne := 0; var prete := false; var chutes := 0; var ici := url; var surgi := {}; var film_en_cours := false; var t_ack := 0; var t0 := Time.get_ticks_msec(); var envoi := func(d: Dictionary) -> void: d.sessionId = ses[0]; ws.send_text(JSON.stringify(d))
	ws.send_text(JSON.stringify({"id": 1, "method": "Target.setDiscoverTargets", "params": {"discover": true}})); ws.send_text(JSON.stringify({"id": 2, "method": "Target.getTargets"}))
	var bat := 0; while not _finir(tour):
		ws.poll(); if ws.get_ready_state() != WebSocketPeer.STATE_OPEN: _rate("Le navigateur s'est fermé.", tour); break
		var ms := Time.get_ticks_msec(); if ms - bat > 2000: bat = ms; _battre()
		while ws.get_available_packet_count() > 0:
			var s := ws.get_packet().get_string_from_utf8(); var j: Variant = JSON.parse_string(s); if not j is Dictionary: continue
			var id := int(j.get("id", 0)); var p: Dictionary = j.get("params", {}); var r: Dictionary = j.get("result", {})
			if id == 2:
				for c: Dictionary in r.get("targetInfos", []): if c.type == "page" and cible == "": cible = c.targetId; ws.send_text(JSON.stringify({"id": 3, "method": "Target.attachToTarget", "params": {"targetId": cible, "flatten": true}}))
				if cible == "": ws.send_text(JSON.stringify({"id": 21, "method": "Target.createTarget", "params": {"url": "about:blank", "newWindow": true, "background": true, "width": L, "height": H}}))   # sans jamais passer devant le jeu
			elif id == 21: ws.send_text(JSON.stringify({"id": 2, "method": "Target.getTargets"}))
			elif id == 3 and r.has("sessionId"):
				ses[0] = r.sessionId
				for x: Array in [["Page.enable", {}], ["Runtime.enable", {}], ["Browser.setDownloadBehavior", {"behavior": "deny"}], ["Emulation.setDeviceMetricsOverride", {"width": L, "height": H, "deviceScaleFactor": 1, "mobile": false}], ["Emulation.setFocusEmulationEnabled", {"enabled": true}], ["Page.addScriptToEvaluateOnNewDocument", {"source": PAGE}], ["Page.navigate", {"url": url}]]: num += 1; ws.send_text(JSON.stringify({"id": 10 + num, "method": x[0], "params": x[1]} if x[0].begins_with("Browser") else {"id": 10 + num, "method": x[0], "params": x[1], "sessionId": ses[0]}))
				_noter(tour, "_pr", true)
			elif id == 41 and r.has("windowId"): ws.send_text(JSON.stringify({"id": 42, "method": "Browser.setWindowBounds", "params": {"windowId": r.windowId, "bounds": {"left": 40, "top": 40, "width": 640, "height": 400}}}))
			elif id >= 1000000:   # l'etat de la page ; chaque question a son numero
				var tx := str((r.get("result", {}) as Dictionary).get("value", "")); var e: Variant = JSON.parse_string(tx) if tx.begins_with("{") else null; manque = not e is Dictionary; if e is Dictionary: prete = true; ici = str(e.get("u", ici)); film_en_cours = e.get("v") is Dictionary; e.ms = ms; _noter(tour, "_et", e)
			elif j.get("method") == "Page.screencastFrame":
				ack = p.sessionId; der = ms
				var im := Image.new(); if im.load_jpg_from_buffer(Marshalls.base64_to_raw(p.data)) == OK: var pt := im.duplicate() as Image; pt.resize(1, 1, Image.INTERPOLATE_TRILINEAR); im.generate_mipmaps(); _noter(tour, "_im", im); _noter(tour, "_my", pt.get_pixel(0, 0))
			elif j.get("method") in ["Target.targetCreated", "Target.targetInfoChanged"]:   # un lien qui veut ouvrir une fenetre s'ouvre sur l'ecran, a la place ; une publicite qui surgit d'un film se ferme
				var c: Dictionary = p.targetInfo; if c.type == "page" and cible != "" and c.targetId != cible and not surgi.has(c.targetId) or surgi.get(c.targetId, 0) > 0:
					surgi[c.targetId] = ms; var u := Navigateur.adresse(str(c.url)); if u != "":
						surgi[c.targetId] = -1; ws.send_text(JSON.stringify({"id": 7, "method": "Target.closeTarget", "params": {"targetId": c.targetId}}))
						if not film_en_cours or _site(u) == _site(ici): envoi.call({"id": 8, "method": "Page.navigate", "params": {"url": u}})
			elif j.get("method") == "Page.frameStartedNavigating" and not p.has("parentFrameId") and p.get("frameId") == cible and p.get("navigationType") == "differentDocument": prete = false; film = false; ack = null; envoi.call({"id": 43, "method": "Page.stopScreencast"})   # pas d'image pendant qu'une page se charge : l'onglet peut y rester
			elif j.get("method") == "Inspector.targetCrashed":
				prete = false; film = false; ack = null; chutes += 1; manque = true
				if chutes > 4: _rate("Cette page ne tient pas debout. Essaie un autre lien.", tour); break
				envoi.call({"id": 44, "method": "Page.navigate", "params": {"url": ici if Navigateur.adresse(ici) != "" else url}})
			elif j.get("method") == "Page.javascriptDialogOpening": envoi.call({"id": 9, "method": "Page.handleJavaScriptDialog", "params": {"accept": p.get("type") == "beforeunload"}})
			elif j.get("method") == "Target.targetDestroyed" and p.get("targetId") == cible: _rate("Le navigateur s'est fermé.", tour)
		if ses[0] != "":
			_m.lock(); var l := _envois.duplicate(); _envois.clear(); var veut := regarde; _m.unlock()
			for x: String in l: ws.send_text(x.left(-1) + ",\"sessionId\":\"" + ses[0] + "\"}")
			if ack != null and ms - t_ack >= 31: t_ack = ms; envoi.call({"id": 6, "method": "Page.screencastFrameAck", "params": {"sessionId": ack}}); ack = null   # trente images par seconde au plus
			for k: String in surgi: if surgi[k] > 0 and ms - surgi[k] > 2500: surgi[k] = -1; ws.send_text(JSON.stringify({"id": 7, "method": "Target.closeTarget", "params": {"targetId": k}}))
			if ms - t_etat > 350: t_etat = ms; ne += 1; envoi.call({"id": 1000000 + ne, "method": "Runtime.evaluate", "params": {"expression": (PAGE + ";" if manque else "") + "window.__ct?__ct.etat():''", "returnByValue": true}})
			if prete and veut != film: film = veut; der = ms; ack = null; envoi.call({"id": 4, "method": "Page.startScreencast", "params": {"format": "jpeg", "quality": 78, "maxWidth": 1024, "maxHeight": 576, "everyNthFrame": 1}} if veut else {"id": 4, "method": "Page.stopScreencast"})
			if film and not visible_ and ms - der > 7000 and images == 0 and ms - t0 > 9000: visible_ = true; ws.send_text(JSON.stringify({"id": 41, "method": "Browser.getWindowForTarget", "params": {"targetId": cible}}))   # certains PC ne dessinent pas une fenetre hors de l'ecran
		OS.delay_msec(3)
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_au_revoir(ws, 1500)
	if _pid > 0:
		var t3 := Time.get_ticks_msec(); while OS.is_process_running(_pid) and Time.get_ticks_msec() - t3 < 1500: OS.delay_msec(20)
		if OS.is_process_running(_pid): OS.kill(_pid)
	_pid = -1; DirAccess.remove_absolute(_dossier + "/jeu")
