import { useId } from 'react';
import Svg, { Circle, Defs, G, LinearGradient, Path, RadialGradient, Stop } from 'react-native-svg';
import type { Trace } from '../domain/trace';
import { useColors } from './theme';

const channel = (hex: string, i: number) => parseInt(hex.slice(1 + 2 * i, 3 + 2 * i), 16);

/** Couleur à la fraction `at` d'un dégradé. */
function mix(colors: string[], at: number): string {
  const x = Math.min(0.9999, Math.max(0, at)) * (colors.length - 1);
  const [a, b] = [colors[Math.floor(x)], colors[Math.floor(x) + 1]];
  return `rgb(${[0, 1, 2].map((i) => Math.round(channel(a, i) + (channel(b, i) - channel(a, i)) * (x % 1))).join(',')})`;
}

/** Courbe douce qui passe par les points (Catmull-Rom). */
function curves(points: [number, number][]): string[] {
  const f = (v: number) => v.toFixed(1);
  return points.slice(1).map((e, i) => {
    const [a, b, g] = [points[Math.max(0, i - 1)], points[i], points[Math.min(points.length - 1, i + 2)]];
    return `M${f(b[0])} ${f(b[1])}C${f(b[0] + (e[0] - a[0]) / 6)} ${f(b[1] + (e[1] - a[1]) / 6)} ${f(e[0] - (g[0] - b[0]) / 6)} ${f(e[1] - (g[1] - b[1]) / 6)} ${f(e[0])} ${f(e[1])}`;
  });
}

/** Halo : largeur (en épaisseurs de trait) et opacité de chaque couche, de la plus large à la plus fine. */
const GLOW = Array.from({ length: 12 }, (_, i) => [13 - i, 0.012 + i * 0.0035]);

/**
 * Un trajet en traînée de phares : du rouge au départ jusqu'au blanc à l'arrivée.
 * `line` est l'épaisseur du trait. En grand, il a son halo et deux feux fins au-dessus.
 */
export function Trail({ trace, width, height, line, pad = line * 4, glow }: {
  trace: Trace; width: number; height: number; line: number; pad?: number; glow?: boolean;
}) {
  const c = useColors();
  const id = useId().replace(/[^a-zA-Z0-9]/g, '');
  const real = trace.filter((p) => p !== null);
  if (real.length < 2 || width <= 0) return null;

  // Le tracé tient dans un carré : on l'agrandit jusqu'à toucher les bords utiles.
  const xs = real.map((p) => p[0]);
  const ys = real.map((p) => p[1]);
  const span = (v: number[]) => Math.max(...v) - Math.min(...v) || 0.001;
  const k = Math.min((width - 2 * pad) / span(xs), (height - 2 * pad) / span(ys));
  const mid = (v: number[]) => (Math.max(...v) + Math.min(...v)) / 2;
  const [mx, my] = [mid(xs), mid(ys)];
  const xy = (p: [number, number]): [number, number] => [width / 2 + (p[0] - mx) * k, height / 2 + (p[1] - my) * k];

  const runs: [number, number][][] = [[]];
  for (const p of trace) {
    if (p) runs[runs.length - 1].push(xy(p));
    else runs.push([]);
  }
  const pieces = runs.flatMap(curves);
  const d = pieces.join('');
  const start = xy(real[0]);
  const end = xy(real[real.length - 1]);
  // Le halo n'a qu'un dégradé droit, du départ vers le point le plus loin. Le trait, lui, suit la route.
  const far = real.map(xy).reduce((m, p) => (Math.hypot(p[0] - start[0], p[1] - start[1]) > Math.hypot(m[0] - start[0], m[1] - start[1]) ? p : m));
  const axis = { x1: start[0], y1: start[1], x2: far[0], y2: far[1] };
  const stroke = { d, fill: 'none', strokeLinecap: 'round' as const, strokeLinejoin: 'round' as const, stroke: `url(#${id})` };
  return (
    <Svg width={width} height={height}>
      <Defs>
        <LinearGradient id={id} {...axis} gradientUnits="userSpaceOnUse">
          {c.trail.map((color, i) => <Stop key={color} offset={i / (c.trail.length - 1)} stopColor={color} />)}
        </LinearGradient>
        {glow && (
          <RadialGradient id={`${id}-feu`}>
            <Stop offset={0} stopColor={c.trail[3]} stopOpacity={0.75} />
            <Stop offset={0.3} stopColor={c.trail[2]} stopOpacity={0.3} />
            <Stop offset={1} stopColor={c.trail[2]} stopOpacity={0} />
          </RadialGradient>
        )}
      </Defs>
      {glow && (
        <G>
          {GLOW.map(([w, o]) => <Path key={w} {...stroke} strokeWidth={line * w} strokeOpacity={o} />)}
        </G>
      )}
      {pieces.map((piece, i) => (
        <Path key={i} {...stroke} d={piece} stroke={mix(c.trail, i / Math.max(1, pieces.length - 1))} strokeWidth={line} />
      ))}
      {glow && <Path {...stroke} stroke={c.isDark ? '#FFFFFF' : c.ground} strokeWidth={line * 0.28} strokeOpacity={0.6} />}
      {glow && <Circle cx={end[0]} cy={end[1]} r={line * 9} fill={`url(#${id}-feu)`} />}
      <Circle cx={end[0]} cy={end[1]} r={line * (glow ? 1.15 : 1.1)} fill={c.trail[3]} />
    </Svg>
  );
}
