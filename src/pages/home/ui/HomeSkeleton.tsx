import { BookDots, Skeleton } from '@/shared/ui/skeleton';

const card = 'glass skel-card flex';

/**
 * The home screen while the summary loads: the same cards, sized like the real ones so nothing jumps.
 * The live region holds the words "Загружаем прогресс" (live regions announce content, not names);
 * the blocks are a busy, hidden-from-readers placeholder next to it, not around it.
 */
export function HomeSkeleton() {
  return (
    <>
      <p role="status" className="sr-only">
        Загружаем прогресс
      </p>
      <div aria-busy="true" className="flex flex-col gap-4">
        <div className="flex h-[60.5px] items-center justify-between">
          <div className="flex flex-col gap-2">
            <Skeleton className="h-3 w-[120px]" />
            <Skeleton className="h-[26px] w-[210px]" />
          </div>
          <Skeleton className="size-[52px] rounded-full!" />
        </div>

        <div className={`${card} h-[171.5px] flex-col gap-2.5 rounded-[30px] p-5`}>
          <div className="flex items-center gap-3.5">
            <Skeleton className="size-[58px] rounded-2xl!" />
            <div className="flex flex-1 flex-col gap-2">
              <Skeleton className="h-2.5 w-[70px]" />
              <Skeleton className="h-[22px] w-[150px]" />
            </div>
          </div>
          <Skeleton className="mt-2 h-3 w-full" />
          <p className="text-violet mt-1 flex items-center text-[13px] font-semibold" aria-hidden="true">
            <BookDots />
            Загружаем прогресс…
          </p>
        </div>

        <div className="grid grid-cols-3 gap-2.5">
          {[0, 1, 2].map((i) => (
            <div key={i} className={`${card} h-[81px] flex-col gap-2.5 rounded-[20px] px-3 py-3.5`}>
              <Skeleton className="h-[22px] w-10" />
              <Skeleton className="h-2.5 w-[54px]" />
            </div>
          ))}
        </div>

        <div className={`${card} h-[157px] flex-col gap-4 rounded-3xl p-4`}>
          <div className="flex items-center gap-3">
            <Skeleton className="size-[54px] rounded-[18px]!" />
            <div className="flex flex-1 flex-col gap-2">
              <Skeleton className="h-[22px] w-[170px]" />
              <Skeleton className="h-2.5 w-[130px]" />
            </div>
          </div>
          <div className="flex justify-between">
            {Array.from({ length: 8 }, (_, i) => (
              <Skeleton key={i} className="size-[30px] rounded-full!" />
            ))}
          </div>
        </div>

        <div className="flex flex-col gap-3">
          <div className="mx-1 mt-2 flex h-6 items-center">
            <Skeleton className="h-4 w-[140px]" />
          </div>
          {[0, 1, 2].map((i) => (
            <div key={i} className={`${card} h-[70px] items-center gap-3.5 rounded-[20px] px-4`}>
              <Skeleton className="size-10 flex-none rounded-full!" />
              <div className="flex flex-1 flex-col gap-2">
                <Skeleton className="h-3 w-4/5" />
                <Skeleton className="h-1.5 w-full" />
              </div>
              <Skeleton className="h-4 w-9" />
            </div>
          ))}
        </div>
      </div>
    </>
  );
}
