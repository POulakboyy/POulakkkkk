import Svg, { Circle, Path } from 'react-native-svg';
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

/** Un trajet dessiné d'un trait : rouge au départ, clair à l'arrivée. `line` est l'épaisseur. */
export function Trail({ trace, width, height, line, pad = line * 2 }: {
  trace: Trace; width: number; height: number; line: number; pad?: number;
}) {
  const c = useColors();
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
  const end = xy(real[real.length - 1]);
  return (
    <Svg width={width} height={height}>
      {pieces.map((d, i) => (
        <Path key={i} d={d} fill="none" strokeLinecap="round" strokeWidth={line} stroke={mix(c.trail, i / Math.max(1, pieces.length - 1))} />
      ))}
      <Circle cx={end[0]} cy={end[1]} r={line * 1.3} fill={c.trail[3]} />
    </Svg>
  );
}
