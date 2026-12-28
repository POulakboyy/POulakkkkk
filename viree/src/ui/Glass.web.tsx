import { useEffect, type CSSProperties } from 'react';
import { StyleSheet, View, type ViewStyle } from 'react-native';
import type { GlassProps } from './glassTypes';
import { Rim } from './Rim';
import { useColors } from './theme';

/** Dévie l'image sur les bords, comme une lentille. Chromium seulement ; ailleurs, simple flou. */
function lens() {
  if (document.getElementById('verre')) return;
  const map = encodeURIComponent(
    `<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100"><defs><linearGradient id="x"><stop offset="0" stop-color="#f00"/><stop offset=".16" stop-color="#800000"/><stop offset=".84" stop-color="#800000"/><stop offset="1"/></linearGradient><linearGradient id="y" x2="0" y2="1"><stop offset="0" stop-color="#0f0"/><stop offset=".22" stop-color="#008000"/><stop offset=".78" stop-color="#008000"/><stop offset="1"/></linearGradient></defs><rect width="100" height="100" fill="url(#x)"/><rect width="100" height="100" fill="url(#y)" style="mix-blend-mode:screen"/></svg>`,
  );
  const holder = document.createElement('div');
  holder.style.cssText = 'position:absolute;width:0;height:0;overflow:hidden';
  holder.innerHTML = `<svg id="verre"><filter id="lentille" x="0" y="0" width="1" height="1" primitiveUnits="objectBoundingBox" color-interpolation-filters="sRGB"><feImage href="data:image/svg+xml,${map}" x="0" y="0" width="1" height="1" preserveAspectRatio="none" result="m"/><feGaussianBlur in="SourceGraphic" stdDeviation=".006" result="b"/><feDisplacementMap in="b" in2="m" scale=".14" xChannelSelector="R" yChannelSelector="G"/></filter></svg>`;
  document.body.append(holder);
}

export function Glass({ radius = 28, strong, interactive: _, style, children, ...rest }: GlassProps) {
  const c = useColors();
  useEffect(lens, []);
  const css: CSSProperties = {
    backdropFilter: strong ? 'blur(22px) saturate(170%)' : 'url(#lentille) saturate(150%)',
    backgroundImage: 'linear-gradient(165deg, rgba(255,255,255,.12), rgba(255,255,255,.02) 42%, transparent 60%, rgba(255,255,255,.07))',
    boxShadow: `inset 0 1px 1px rgba(255,255,255,.18), 0 18px 40px -18px rgba(0,0,0,${c.isDark ? 0.8 : 0.28})`,
  };
  return (
    <View style={[{ borderRadius: radius, overflow: 'hidden', backgroundColor: strong ? c.glassStrong : c.glass }, css as ViewStyle, style]} {...rest}>
      {children}
      <View pointerEvents="none" style={StyleSheet.absoluteFill}><Rim radius={radius} /></View>
    </View>
  );
}
