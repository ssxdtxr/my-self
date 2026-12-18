import { useEffect, useRef } from 'react';
import { formatToday } from '@/shared/lib/format';

/** `focusTitle`: move focus to the page title on mount (after a retry the focused button is gone). */
export function HomeHeader({ level, today, focusTitle = false }: { level: number; today: Date; focusTitle?: boolean }) {
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => {
    if (focusTitle) title.current?.focus();
  }, [focusTitle]);
  return (
    <header className="flex items-center justify-between">
      <div>
        <p className="text-muted text-[13px] font-medium">{formatToday(today)}</p>
        <h1
          ref={title}
          tabIndex={-1}
          className="font-display mt-0.5 text-[26px] font-bold tracking-[-0.5px] outline-none"
        >
          Книжный квест
        </h1>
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
