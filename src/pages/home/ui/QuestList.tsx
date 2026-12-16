import type { ComponentType, ReactNode } from 'react';
import type { Quest, QuestId } from '@/shared/api';
import { IconCheck, IconNewAuthor, IconPages, IconStar, type IconProps } from '@/shared/ui/quest-icons';

const ICONS: Record<QuestId, ComponentType<IconProps>> = {
  twoBooks: IconPages,
  newAuthor: IconNewAuthor,
  fiveStars: (props) => <IconStar filled {...props} />,
};

/** `note` goes between the heading and the list (e.g. "all quests done"). */
export function QuestList({ quests, note }: { quests: Quest[]; note?: ReactNode }) {
  return (
    <section aria-labelledby="home-quests" className="flex flex-col gap-3">
      <h2 id="home-quests" className="font-display mx-1 mt-2 text-base font-bold">
        Квесты недели
      </h2>
      {note}
      <ul className="flex flex-col gap-3">
        {quests.map((q) => {
          const Icon = q.done ? IconCheck : ICONS[q.id];
          const shown = Math.min(q.current, q.goal);
          return (
            <li key={q.id} className="glass flex items-center gap-3.5 rounded-[20px] px-4 py-3.5">
              <span className="flex size-10 flex-none items-center justify-center rounded-full bg-white/78 shadow-[inset_0_0_0_1px_rgb(27_20_51/0.06),0_4px_12px_rgb(60_40_130/0.08)]">
                <Icon size={26} aria-hidden="true" />
              </span>
              <div className="min-w-0 flex-1">
                <p className="text-sm font-semibold">{q.title}</p>
                <div
                  role="progressbar"
                  aria-label={q.title}
                  aria-valuemin={0}
                  aria-valuemax={q.goal}
                  aria-valuenow={shown}
                  className="mt-2 h-1.5 overflow-hidden rounded-[3px] bg-ink/8"
                >
                  <div className="bg-mint h-full rounded-[3px]" style={{ width: `${(shown / q.goal) * 100}%` }} />
                </div>
              </div>
              <div className="flex-none text-right">
                <p className="text-amber-ink text-[13px] font-bold">+{q.reward}</p>
                <p className="text-muted text-xs">{q.done ? 'готово' : `${shown} / ${q.goal}`}</p>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
