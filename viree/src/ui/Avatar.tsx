import { View } from 'react-native';
import type { Trace } from '../domain/trace';
import { useColors } from './theme';
import { Trail } from './Trail';

/** Le portrait d'une personne est une route, pas une photo : rien à modérer, et chacun a la sienne. */
export function Avatar({ trace, size }: { trace: Trace; size: number }) {
  const c = useColors();
  return (
    <View style={{ width: size, height: size, borderRadius: size / 2, backgroundColor: c.line, overflow: 'hidden' }}>
      <Trail trace={trace} width={size} height={size} line={Math.max(2, size / 26)} pad={size * 0.24} />
    </View>
  );
}
