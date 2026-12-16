import { Link } from '@tanstack/react-router';
import type { ComponentType, ReactNode } from 'react';
import type { IconProps } from '@/shared/ui/quest-icons';

interface Props {
  title: string;
  icon: ComponentType<IconProps>;
  children: ReactNode;
}

export function Placeholder({ title, icon: Icon, children }: Props) {
  return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col items-center justify-center gap-4 px-6 pb-32 text-center">
      <div className="glass flex size-24 items-center justify-center rounded-[32px]">
        <Icon size={56} aria-hidden="true" />
      </div>
      <h1 className="font-display text-2xl font-bold">{title}</h1>
      <p className="text-muted">{children}</p>
      <Link to="/" className="rounded-full bg-ink px-5 py-3 text-sm font-semibold text-white">
        На главную
      </Link>
    </main>
  );
}
