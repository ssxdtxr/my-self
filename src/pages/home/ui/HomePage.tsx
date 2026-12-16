import { useQuery } from '@tanstack/react-query';
import { queryKeys, useApi, type Summary } from '@/shared/api';
import { QuestsDone, StartQuest, StreakLost } from './HomeEmpty';
import { HomeHeader } from './HomeHeader';
import { LevelCard } from './LevelCard';
import { QuestList } from './QuestList';
import { RecentBooks } from './RecentBooks';
import { StatsRow } from './StatsRow';
import { StreakCard } from './StreakCard';

export function HomePage() {
  const api = useApi();
  const summary = useQuery({ queryKey: queryKeys.summary(), queryFn: ({ signal }) => api.getSummary({ signal }) });

  return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col gap-4 px-4 pt-14 pb-36">
      {summary.isPending && (
        <>
          <h1 className="font-display text-[26px] font-bold">Книжный квест</h1>
          <p role="status" className="text-muted">
            Загружаем прогресс…
          </p>
        </>
      )}

      {summary.isError && (
        <>
          <h1 className="font-display text-[26px] font-bold">Книжный квест</h1>
          <div role="alert" className="glass rounded-3xl p-5">
            <p className="font-semibold">Не удалось загрузить прогресс</p>
            <p className="text-muted text-sm">{summary.error.message}</p>
            <button
              type="button"
              className="mt-3 rounded-full bg-ink px-4 py-2 text-sm font-semibold text-white"
              onClick={() => void summary.refetch()}
            >
              Повторить
            </button>
          </div>
        </>
      )}

      {summary.isSuccess && <HomeContent summary={summary.data} today={new Date()} />}
    </main>
  );
}

function HomeContent({ summary, today }: { summary: Summary; today: Date }) {
  const newbie = summary.bookCount === 0;
  const allQuestsDone = summary.quests.every((q) => q.done);
  return (
    <>
      <HomeHeader level={summary.level} today={today} />
      <LevelCard {...summary} />
      {newbie ? (
        <StartQuest />
      ) : (
        <>
          <StatsRow {...summary} />
          {summary.weekStreak > 0 ? (
            <StreakCard weekStreak={summary.weekStreak} recentWeeks={summary.recentWeeks} />
          ) : (
            <StreakLost />
          )}
        </>
      )}
      <QuestList
        quests={summary.quests}
        note={allQuestsDone && <QuestsDone resetAt={summary.questsResetAt} today={today} />}
      />
      <RecentBooks books={summary.recentBooks} />
    </>
  );
}
