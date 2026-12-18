import { Link } from '@tanstack/react-router';
import { daysUntil, plural } from '@/shared/lib/format';
import { EmptyState } from '@/shared/ui/empty-state';

/** No books yet: the first step, in place of counters and the streak. */
export function StartQuest() {
  return (
    <EmptyState
      art="start"
      title="Начни свой квест"
      actions={
        <Link to="/add" className="btn-cta">
          Добавить книгу
        </Link>
      }
      hint="Первая книга сразу даёт медаль «Первая страница» и карточку автора."
    >
      Добавь прочитанную книгу — получишь опыт, карточку автора и первое достижение. Чем больше книг и авторов, тем выше
      уровень.
    </EmptyState>
  );
}

/** Books exist, but no week streak: in place of the streak card. */
export function StreakLost() {
  return (
    <EmptyState
      art="candle"
      title="Серия погасла"
      compact
      actions={
        <Link to="/add" className="btn-cta">
          Зажечь снова
        </Link>
      }
    >
      На этой неделе ещё нет книг. Одна книга до воскресенья — и огонь загорится снова.
    </EmptyState>
  );
}

/** Every weekly quest is done: when the next ones come. */
export function QuestsDone({ resetAt, today }: { resetAt: string; today: Date }) {
  const days = daysUntil(resetAt, today);
  // 0 or less: the summary was fetched before the reset and is shown on the reset day itself.
  const when = days <= 0 ? 'сегодня' : days === 1 ? 'завтра' : `через ${days} ${plural(days, ['день', 'дня', 'дней'])}`;
  return (
    <EmptyState art="done" title="Все квесты недели выполнены" compact headingLevel={3}>
      Новые появятся {when}, в понедельник. А опыт за книги идёт как обычно.
    </EmptyState>
  );
}
