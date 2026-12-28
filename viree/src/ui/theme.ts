import { useColorScheme } from 'react-native';

/** Couleurs de la signalisation : bleu et vert des panneaux, jaune des marquages provisoires. */
const light = {
  ground: '#E4EAED',
  panel: '#FFFFFF',
  ink: '#12212B',
  soft: '#50616C',
  line: '#C6D1D7',
  sign: '#0A4FA3',
  signPressed: '#083F83',
  onSign: '#FFFFFF',
  road: '#0A4FA3',
  fresh: '#0B7A4B',
  mark: '#C27A00',
  danger: '#AE2418',
};

const dark: typeof light = {
  ground: '#0F1C25',
  panel: '#1A2B37',
  ink: '#F2F6F8',
  soft: '#A3B5C0',
  line: '#33485660',
  sign: '#1763BF',
  signPressed: '#1254A5',
  onSign: '#FFFFFF',
  road: '#6FB0FF',
  fresh: '#4CCB92',
  mark: '#FFC43D',
  danger: '#FF8A7D',
};

export const theme = { light, dark };
export type Colors = typeof light;

export function useColors(): Colors & { isDark: boolean } {
  const isDark = useColorScheme() === 'dark';
  return { ...(isDark ? dark : light), isDark };
}

/** Overpass est dessinée d'après l'alphabet des panneaux routiers. */
export const font = {
  regular: 'Overpass_400Regular',
  semi: 'Overpass_600SemiBold',
  bold: 'Overpass_700Bold',
  heavy: 'Overpass_800ExtraBold',
};

export const space = { page: 20, gap: 12, tap: 56 };
