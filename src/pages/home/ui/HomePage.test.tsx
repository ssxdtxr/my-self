import { screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { formatNumber } from '@/shared/lib/format';
import { renderWithApi, testApi } from '@/shared/lib/testing';
import { HomePage } from './HomePage';

async function renderHome(scenario: 'demo' | 'newbie' = 'demo') {
  const api = testApi({ scenario });
  const summary = await api.getSummary();
  const rendered = renderWithApi(<HomePage />, { api });
  await screen.findByRole('region', { name: 'Уровень' });
  return { ...rendered, summary };
}

describe('HomePage', () => {
  it('shows the level, its title and progress to the next level', async () => {
    const { summary } = await renderHome();
    const level = screen.getByRole('region', { name: 'Уровень' });
    expect(within(level).getByText('Уровень 5')).toBeInTheDocument();
    expect(within(level).getByText('Архивариус')).toBeInTheDocument();
    expect(within(level).getByText(formatNumber(summary.xp).replace('\u00a0', ' '))).toBeInTheDocument();
    const bar = within(level).getByRole('progressbar', { name: 'Опыт до уровня 6' });
    expect(bar).toHaveAttribute('aria-valuenow', String(summary.xpIntoLevel));
    expect(bar).toHaveAttribute('aria-valuemax', '400');
    expect(within(level).getByText(`ещё ${400 - summary.xpIntoLevel} до уровня 6`)).toBeInTheDocument();
  });

  it('shows the counters with Russian plurals', async () => {
    const { summary } = await renderHome();
    const stats = screen.getByRole('list', { name: 'Итоги' });
    expect(within(stats).getByText('9')).toBeInTheDocument();
    expect(within(stats).getByText('книг')).toBeInTheDocument();
    expect(within(stats).getByText(String(summary.authorCount))).toBeInTheDocument();
    expect(within(stats).getByText('авторов')).toBeInTheDocument();
    expect(within(stats).getByText('3,1k')).toBeInTheDocument();
  });

  it('shows the week streak with the last 8 weeks, this week last', async () => {
    await renderHome();
    const streak = screen.getByRole('region', { name: 'Серия' });
    expect(within(streak).getByText('9')).toBeInTheDocument();
    expect(within(streak).getByText('недель подряд')).toBeInTheDocument();
    expect(within(streak).getByText('Эта неделя засчитана')).toBeInTheDocument();
    const weeks = within(streak).getAllByRole('listitem');
    expect(weeks).toHaveLength(8);
    expect(weeks[7]).toHaveAccessibleName('Эта неделя: есть книга');
    expect(weeks[0]).toHaveAccessibleName('Неделя с 26 октября: есть книга');
  });

  it('lists the weekly quests with progress and reward', async () => {
    const { summary } = await renderHome();
    const quests = within(screen.getByRole('region', { name: 'Квесты недели' })).getAllByRole('listitem');
    expect(quests).toHaveLength(3);
    summary.quests.forEach((q, i) => {
      const item = quests[i];
      expect(item).toHaveTextContent(q.title);
      expect(item).toHaveTextContent(`+${q.reward}`);
      expect(item).toHaveTextContent(q.done ? 'готово' : `${q.current} / ${q.goal}`);
    });
  });

  it('shows the three latest books with the XP each brought', async () => {
    const { summary } = await renderHome();
    const books = within(screen.getByRole('region', { name: 'Последние трофеи' })).getAllByRole('listitem');
    expect(books).toHaveLength(3);
    summary.recentBooks.forEach((b, i) => {
      expect(books[i]).toHaveTextContent(b.title);
      expect(books[i]).toHaveTextContent(b.author);
      expect(books[i]).toHaveTextContent(`+${b.xp}`);
    });
  });

  it('a streak that started this week reads in the singular', async () => {
    await renderHome('newbie');
    const streak = screen.getByRole('region', { name: 'Серия' });
    expect(within(streak).getByText('неделя подряд')).toBeInTheDocument();
  });

  it('shows an error with a retry that recovers', async () => {
    let broken = true;
    const real = testApi();
    const api = {
      ...real,
      getSummary: () => (broken ? Promise.reject(new Error('Сервер недоступен')) : real.getSummary()),
    };
    const { user } = renderWithApi(<HomePage />, { api });
    expect(await screen.findByRole('alert')).toHaveTextContent('Сервер недоступен');
    broken = false;
    await user.click(screen.getByRole('button', { name: 'Повторить' }));
    expect(await screen.findByText('Уровень 5')).toBeInTheDocument();
  });
});
