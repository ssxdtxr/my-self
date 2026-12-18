import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { queryKeys, useApi, type Summary } from '@/shared/api';
import { QuestsDone, StartQuest, StreakLost } from './HomeEmpty';
import { HomeHeader } from './HomeHeader';
import { HomeLoadError } from './HomeLoadError';
import { HomeSkeleton } from './HomeSkeleton';
import { LevelCard } from './LevelCard';
import { QuestList } from './QuestList';
import { RecentBooks } from './RecentBooks';
import { StatsRow } from './StatsRow';
import { StreakCard } from './StreakCard';
import './home-motion.css';

export function HomePage() {
  const api = useApi();
  const summary = useQuery({ queryKey: queryKeys.summary(), queryFn: ({ signal }) => api.getSummary({ signal }) });

  // A retry without data puts the query back to "pending" and drops the error; keep showing the error
  // screen (with a busy button) until the retry settles.
  const [lastError, setLastError] = useState<unknown>(null);
  if (summary.error && summary.error !== lastError) setLastError(summary.error);
  if (summary.isSuccess && lastError) setLastError(null);
  const failed = summary.isError || (lastError !== null && !summary.isSuccess);

  return (
    <main
      aria-busy={summary.isPending && !failed}
      className={`${summary.isSuccess ? 'home-cascade ' : ''}mx-auto flex min-h-dvh max-w-md flex-col gap-4 px-4 pt-14 pb-36`}
    >
      {summary.isSuccess && <HomeContent summary={summary.data} today={new Date()} />}
      {failed && <h1 className="font-display text-[26px] font-bold">Книжный квест</h1>}

      {failed && (
        <HomeLoadError
          error={summary.error ?? lastError}
          retrying={summary.isFetching}
          onRetry={() => void summary.refetch()}
        />
      )}

      {summary.isPending && !failed && <HomeSkeleton />}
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
