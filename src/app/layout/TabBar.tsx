import { Link } from '@tanstack/react-router';
import type { ComponentType } from 'react';
import { IconAuthors, IconAwards, IconPlus, IconQuest, IconShelf, type IconProps } from '@/shared/ui/quest-icons';

const TABS: { to: '/' | '/shelf' | '/authors' | '/awards'; label: string; icon: ComponentType<IconProps> }[] = [
  { to: '/', label: 'Главная', icon: IconQuest },
  { to: '/shelf', label: 'Полка', icon: IconShelf },
  { to: '/authors', label: 'Авторы', icon: IconAuthors },
  { to: '/awards', label: 'Награды', icon: IconAwards },
];

/** Bottom navigation from the canvas: an icon-only glass capsule and a separate coral "add" button. */
export function TabBar() {
  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-0 z-40 pb-[max(1.25rem,env(safe-area-inset-bottom))]">
      <div className="pointer-events-auto mx-auto flex max-w-md items-center gap-2.5 px-4">
        <nav aria-label="Разделы" className="glass flex h-[66px] flex-1 gap-0.5 rounded-[33px] p-[7px]">
          {TABS.map(({ to, label, icon: Icon }) => (
            <Link
              key={to}
              to={to}
              aria-label={label}
              title={label}
              activeOptions={{ exact: to === '/', includeSearch: false }}
              className="tab text-muted flex h-[52px] flex-1 items-center justify-center rounded-[26px]"
              activeProps={{ className: 'on bg-violet/12 text-violet-deep shadow-[inset_0_1px_0_#fff]' }}
            >
              {({ isActive }) => <Icon size={26} aria-hidden="true" className={isActive ? undefined : 'is-muted'} />}
            </Link>
          ))}
        </nav>
        <Link
          to="/add"
          aria-label="Добавить прочитанную книгу"
          title="Добавить книгу"
          className="flex size-[66px] flex-none items-center justify-center rounded-full bg-linear-135 from-coral to-[#f2577f] shadow-[inset_0_1.5px_0_rgb(255_255_255/0.55),0_12px_28px_rgb(242_87_127/0.35)]"
        >
          <IconPlus size={30} aria-hidden="true" />
        </Link>
      </div>
    </div>
  );
}
