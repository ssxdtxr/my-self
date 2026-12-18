import { useQuery } from '@tanstack/react-query';
import { useState, type ReactNode } from 'react';
import { queryKeys, useApi, type Summary } from '@/shared/api';
import { QuestsDone, StartQuest, StreakLost } from './HomeEmpty';
import { HomeHeader } from './HomeHeader';
import { HomeLoadError, HomeRefreshError } from './HomeLoadError';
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

  const data = summary.data;
  const retry = () => void summary.refetch();

  // A retry without data puts the query back to "pending" and drops the error; keep showing the error
  // screen (with a busy button) until the retry settles.
  const [lastError, setLastError] = useState<unknown>(null);
  if (summary.error && summary.error !== lastError) setLastError(summary.error);
  if (summary.isSuccess && lastError) setLastError(null);
  // The full error screen is only for "nothing to show"; a failed refresh keeps the loaded progress.
  const failed = data === undefined && (summary.isError || lastError !== null);

  // After the error screen the focused "Повторить" button disappears; the title takes the focus.
  const [recovering, setRecovering] = useState(false);
  if (failed && !recovering) setRecovering(true);

  return (
    <main className={`${data ? 'home-cascade ' : ''}mx-auto flex min-h-dvh max-w-md flex-col gap-4 px-4 pt-14 pb-36`}>
      {data && (
        <HomeContent
          summary={data}
          today={new Date()}
          focusTitle={recovering}
          notice={summary.isError && <HomeRefreshError retrying={summary.isFetching} onRetry={retry} />}
        />
      )}
      {failed && <h1 className="font-display text-[26px] font-bold">Книжный квест</h1>}

      {failed && <HomeLoadError error={summary.error ?? lastError} retrying={summary.isFetching} onRetry={retry} />}

      {summary.isPending && !failed && <HomeSkeleton />}
    </main>
  );
}

interface ContentProps {
  summary: Summary;
  today: Date;
  focusTitle: boolean;
  /** Shown under the header, e.g. "could not refresh". */
  notice: ReactNode;
}

function HomeContent({ summary, today, focusTitle, notice }: ContentProps) {
  const newbie = summary.bookCount === 0;
  const allQuestsDone = summary.quests.every((q) => q.done);
  return (
    <>
      <HomeHeader level={summary.level} today={today} focusTitle={focusTitle} />
      {notice}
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
