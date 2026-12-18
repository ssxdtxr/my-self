import type { Summary } from '@/shared/api';
import { formatNumber } from '@/shared/lib/format';
import { CountUp } from '@/shared/ui/count-up';
import { IconLevel, IconXp } from '@/shared/ui/quest-icons';

type Props = Pick<Summary, 'level' | 'levelTitle' | 'xp' | 'xpIntoLevel' | 'xpPerLevel'>;

export function LevelCard({ level, levelTitle, xp, xpIntoLevel, xpPerLevel }: Props) {
  const next = level + 1;
  const pct = Math.min(100, (xpIntoLevel / xpPerLevel) * 100);
  return (
    <section aria-label="Уровень" className="glass rounded-[30px] px-[18px] pt-[18px] pb-4">
      <div className="flex items-center gap-3.5">
        <IconLevel size={58} value={level} aria-hidden="true" />
        <div className="min-w-0 flex-1">
          <p className="text-muted text-xs font-semibold tracking-[1px] uppercase">Уровень {level}</p>
          <p className="font-display mt-[3px] text-[22px] font-bold">{levelTitle}</p>
        </div>
        <div className="flex-none text-right">
          <p className="font-display text-amber-ink text-base font-bold whitespace-nowrap">
            <CountUp value={xp} format={formatNumber} duration={1100} />
          </p>
          <p className="text-muted mt-0.5 text-[11px] font-semibold">XP всего</p>
        </div>
      </div>
      <div className="mt-4 flex items-center gap-2.5">
        <div
          role="progressbar"
          aria-label={`Опыт до уровня ${next}`}
          aria-valuemin={0}
          aria-valuemax={xpPerLevel}
          aria-valuenow={xpIntoLevel}
          className="xp-track h-4 flex-1 rounded-lg bg-ink/7"
        >
          <div
            className="xp-fill h-full rounded-lg bg-linear-90 from-[#ffc861] to-pink shadow-[0_0_10px_rgb(255_140_120/0.45)] transition-[width] duration-600"
            style={{ width: `${pct}%` }}
          />
        </div>
        <div
          title="Следующий уровень"
          aria-hidden="true"
          className="next-lvl font-display text-violet flex size-8 flex-none items-center justify-center rounded-[11px] border-2 border-dashed border-violet/45 bg-violet/6 text-[13px] font-bold"
        >
          {next}
        </div>
      </div>
      <div className="text-muted mt-2.5 flex items-center gap-1.5 text-[13px]">
        <IconXp size={18} aria-hidden="true" />
        <strong className="text-ink">
          <CountUp value={xpIntoLevel} format={(n) => `${n} / ${xpPerLevel} XP`} duration={1100} />
        </strong>
        <span className="ml-auto">
          ещё {xpPerLevel - xpIntoLevel} до уровня {next}
        </span>
      </div>
    </section>
  );
}
