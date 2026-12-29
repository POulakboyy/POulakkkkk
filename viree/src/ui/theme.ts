import { useColorScheme } from 'react-native';

/**
 * Du bitume, de l'encre, et une seule couleur : la route parcourue, du rouge des feux arrière
 * au blanc des phares. Rien d'autre n'est coloré.
 */
const dark = {
  ground: '#101114',
  surface: '#1B1C20',
  ink: '#F4F3F0',
  soft: '#A3A4AB',
  line: '#2B2C31',
  trail: ['#FF2B45', '#FF6A21', '#FFB547', '#FFF3DB'],
  known: '#66676F',
  accent: '#FF8A3D',
  danger: '#FF7D78',
  glass: '#1B1C20',
};

const light: typeof dark = {
  ground: '#F5F5F3',
  surface: '#FFFFFF',
  ink: '#15161A',
  soft: '#5D5E66',
  line: '#E0E0DC',
  trail: ['#C4102C', '#D63E10', '#BE6400', '#9A6F00'],
  known: '#85857F',
  accent: '#B84300',
  danger: '#B3141F',
  glass: '#FFFFFF',
};

export const theme = { light, dark };
export type Colors = typeof dark;

export function useColors(): Colors & { isDark: boolean } {
  const isDark = useColorScheme() !== 'light';
  return { ...(isDark ? dark : light), isDark };
}

export const font = {
  /** Le nom de l'appli et les nombres. Dessinée pour elle, voir design/police.py. */
  trace: 'VireeTrace',
  text: 'InstrumentSans_400Regular',
  strong: 'InstrumentSans_600SemiBold',
};

export const space = { page: 20, gap: 12, tap: 52 };

/** Un bouton ou un champ ; un gros bouton ou un encadré ; le panneau qui les contient. */
export const radius = { control: 12, block: 18, panel: 28 };

/** Place occupée en bas par la barre d'onglets flottante. */
export const tabBar = { height: 62, below: (inset: number) => Math.max(inset - 6, 12) };
export const tabSpace = (inset: number) => tabBar.height + tabBar.below(inset) + 14;
