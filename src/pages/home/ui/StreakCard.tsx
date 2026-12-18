import type { WeekMark } from '@/shared/api';
import { formatDayMonth, formatDayMonthLong, plural } from '@/shared/lib/format';
import { CountUp } from '@/shared/ui/count-up';
import { IconCheck, IconFlame } from '@/shared/ui/quest-icons';

export function StreakCard({ weekStreak, recentWeeks }: { weekStreak: number; recentWeeks: WeekMark[] }) {
  const thisWeekCounted = recentWeeks.at(-1)?.active ?? false;
  return (
    <section aria-label="Серия" className="glass rounded-3xl px-4 pt-4 pb-3.5">
      <div className="flex items-center gap-3">
        <div className="flex size-[54px] flex-none items-center justify-center rounded-[18px] bg-linear-160 from-[#fff3e4] to-[#ffe1e8] shadow-[inset_0_0_0_1px_rgb(255_140_90/0.18)]">
          <IconFlame size={40} aria-hidden="true" />
        </div>
        <div className="min-w-0 flex-1">
          <p className="flex items-baseline gap-1.5">
            <span className="font-display text-[26px] font-bold text-[#e5612f]">
              <CountUp value={weekStreak} duration={800} />
            </span>
            <span className="text-[15px] font-bold">{plural(weekStreak, ['неделя', 'недели', 'недель'])} подряд</span>
          </p>
          {thisWeekCounted ? (
            <p className="mt-[3px] flex items-center gap-1 text-xs font-semibold whitespace-nowrap text-[#13875f]">
              <IconCheck size={16} aria-hidden="true" />
              Эта неделя засчитана
            </p>
          ) : (
            <p className="text-amber-ink mt-[3px] text-xs font-semibold">Прочитай книгу до воскресенья</p>
          )}
        </div>
      </div>
      <ol className="relative mt-4 flex justify-between">
        <li
          aria-hidden="true"
          className="absolute inset-x-[15px] top-[14px] h-[3px] rounded-sm bg-linear-90 from-[#ff9f5a]/30 to-[#ff9f5a]"
        />
        {recentWeeks.map((w, i) => {
          const now = i === recentWeeks.length - 1;
          const name = `${now ? 'Эта неделя' : `Неделя с ${formatDayMonthLong(w.week)}`}: ${w.active ? 'есть книга' : 'нет книг'}`;
          return (
            <li key={w.week} aria-label={name} className="relative flex flex-col items-center gap-[5px]">
              <span
                className={`flex size-[30px] items-center justify-center rounded-full bg-white ${
                  w.active
                    ? 'shadow-[0_0_0_2px_rgb(255_159_90/0.45),0_4px_10px_rgb(255_120_80/0.15)]'
                    : 'shadow-[0_0_0_2px_rgb(27_20_51/0.1)]'
                } ${now ? 'scale-[1.18] shadow-[0_0_0_2.5px_#f5a524,0_6px_16px_rgb(245_165_36/0.35)]' : ''}`}
              >
                <IconFlame size={20} aria-hidden="true" className={w.active ? undefined : 'is-muted'} />
              </span>
              <span
                aria-hidden="true"
                className={`text-[10.5px] whitespace-nowrap ${now ? 'text-ink font-bold' : 'text-muted'}`}
              >
                {now ? 'сейчас' : formatDayMonth(w.week)}
              </span>
            </li>
          );
        })}
      </ol>
    </section>
  );
}
