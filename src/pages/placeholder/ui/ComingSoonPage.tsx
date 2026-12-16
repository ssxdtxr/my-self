import type { ComponentType } from 'react';
import type { IconProps } from '@/shared/ui/quest-icons';
import { Placeholder } from './Placeholder';

/** A section that is not built yet. */
export function ComingSoonPage({ title, icon }: { title: string; icon: ComponentType<IconProps> }) {
  return (
    <Placeholder title={title} icon={icon}>
      Скоро здесь появится
    </Placeholder>
  );
}
