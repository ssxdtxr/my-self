import { formatToday } from '@/shared/lib/format';

export function HomeHeader({ level, today }: { level: number; today: Date }) {
  return (
    <header className="flex items-center justify-between">
      <div>
        <p className="text-muted text-[13px] font-medium">{formatToday(today)}</p>
        <h1 className="font-display mt-0.5 text-[26px] font-bold tracking-[-0.5px]">Книжный квест</h1>
      </div>
      <div
        className="glass font-display flex size-[52px] items-center justify-center rounded-full text-lg font-bold"
        aria-hidden="true"
      >
        {level}
      </div>
    </header>
  );
}
