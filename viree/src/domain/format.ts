/** Mise en forme française, sans dépendre du moteur de langue du téléphone. */
const NBSP = '\u00a0';

const DAYS = ['dimanche', 'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi'];
const MONTHS = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

const pad = (n: number) => String(n).padStart(2, '0');

export function integer(n: number): string {
  return String(Math.round(n)).replace(/\B(?=(\d{3})+$)/g, NBSP);
}

/** 7,4 sous 100 km, 128 au-delà. */
export function kmValue(m: number): string {
  const km = m / 1000;
  return km < 99.95 ? km.toFixed(1).replace('.', ',') : integer(km);
}

export const km = (m: number) => `${kmValue(m)}${NBSP}km`;
export const kmhValue = (mps: number) => String(Math.round(mps * 3.6));
export const kmh = (mps: number) => `${kmhValue(mps)}${NBSP}km/h`;

export function duration(ms: number): string {
  const total = Math.max(0, Math.round(ms / 60_000));
  const h = Math.floor(total / 60);
  return h === 0 ? `${total}${NBSP}min` : `${integer(h)}${NBSP}h${NBSP}${pad(total % 60)}`;
}

export function time(t: number): string {
  const d = new Date(t);
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function day(t: number, now = Date.now()): string {
  const d = new Date(t);
  const year = d.getFullYear() === new Date(now).getFullYear() ? '' : ` ${d.getFullYear()}`;
  const first = d.getDate() === 1 ? '1er' : String(d.getDate());
  return `${DAYS[d.getDay()]} ${first} ${MONTHS[d.getMonth()]}${year}`;
}

/** « décembre 2026 » */
export const monthOf = (t: number) => `${monthName(t)} ${new Date(t).getFullYear()}`;
export const monthName = (t: number) => MONTHS[new Date(t).getMonth()];
export const capital = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);
export const plural = (n: number, one: string, many = `${one}s`) =>
  `${integer(n)}${NBSP}${Math.abs(n) < 2 ? one : many}`;
