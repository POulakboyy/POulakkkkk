import type { ViewProps } from 'react-native';

export interface GlassProps extends ViewProps {
  radius?: number;
  /** Au-dessus de la carte, le verre est plus opaque pour rester lisible en plein soleil. */
  strong?: boolean;
  /** Réagit au doigt, sur les iPhone qui le permettent. */
  interactive?: boolean;
}
