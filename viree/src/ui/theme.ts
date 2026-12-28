import { useColorScheme } from 'react-native';

/**
 * La route de nuit en pose longue. Le rouge des feux arrière s'éclaircit jusqu'au blanc des phares :
 * ce dégradé est la seule couleur vive, tout le reste est du bitume et du verre.
 */
const dark = {
  ground: '#090A0D',
  ink: '#F7F5F2',
  soft: '#A9AAB3',
  line: '#FFFFFF1F',
  trail: ['#FF2B45', '#FF6A21', '#FFB547', '#FFF3DB'],
  /** Même dégradé, assez contrasté partout pour écrire un nombre. */
  digits: ['#FF3B50', '#FF7430', '#FFB547', '#FFE9BF'],
  /** Route déjà faite : la braise, sans l'éclat. */
  ember: '#B23A50',
  light: '#FFC266',
  danger: '#FF7D78',
  onTrail: '#1A0705',
  glass: '#FFFFFF14',
  glassStrong: '#121317F2',
  glassTint: '#12131780',
  rim: ['#FFFFFF8C', '#FFFFFF14', '#FFFFFF08', '#FFFFFF47'],
  halo: ['#FF3A3A', '#FF9A3D', '#5B6CFF'],
  haloOpacity: 0.2,
};

const light: typeof dark = {
  ground: '#E6E7EB',
  ink: '#121318',
  soft: '#52545E',
  line: '#12131821',
  trail: ['#D3112F', '#E8420C', '#F07A00', '#F5A000'],
  digits: ['#B00D35', '#CF2418', '#D24300', '#C24E00'],
  ember: '#96606A',
  light: '#A84300',
  danger: '#B3141F',
  onTrail: '#FFFFFF',
  glass: '#FFFFFF80',
  glassStrong: '#F6F6F8F5',
  glassTint: '#FFFFFF80',
  rim: ['#FFFFFF', '#FFFFFF66', '#FFFFFF40', '#FFFFFFD9'],
  halo: ['#FF6B4A', '#FFB45C', '#8C9BFF'],
  haloOpacity: 0.26,
};

export const theme = { light, dark };
export type Colors = typeof dark;

export function useColors(): Colors & { isDark: boolean } {
  const isDark = useColorScheme() !== 'light';
  return { ...(isDark ? dark : light), isDark };
}

export const font = {
  /** Titres, boutons et nombres. Dessinée pour l'appli, voir design/police.py. */
  trace: 'VireeTrace',
  /** Grands nombres à trois lignes. Chiffres, virgule et tiret seulement. */
  phares: 'VireePhares',
  text: 'InstrumentSans_400Regular',
  textStrong: 'InstrumentSans_600SemiBold',
};

export const space = { page: 20, gap: 12, tap: 56 };

/** Place occupée en bas par la barre d'onglets flottante. */
export const tabBar = { height: 66, below: (inset: number) => Math.max(inset - 6, 14) };
export const tabSpace = (inset: number) => tabBar.height + tabBar.below(inset) + 14;

