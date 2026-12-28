import type { ViewProps } from 'react-native';

export interface GlassProps extends ViewProps {
  radius?: number;
  /** Réagit au doigt, sur les iPhone qui le permettent. */
  interactive?: boolean;
}
