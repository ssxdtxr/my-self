import { render, screen, within } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ApiError, type Scenario } from '@/shared/api';
import { formatNumber } from '@/shared/lib/format';
import { renderWithApi, testApi } from '@/shared/lib/testing';
import { QuestsDone } from './HomeEmpty';
import { HomePage } from './HomePage';

async function renderHome(scenario: Scenario = 'demo') {
  const api = testApi({ scenario });
  const summary = await api.getSummary();
  const rendered = renderWithApi(<HomePage />, { api, route: '/' });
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
    // The word agrees with the number on screen, not with the exact 3104.
    expect(within(stats).getByText('страниц')).toBeInTheDocument();
  });

  it('section titles are level-2 headings under the page title', async () => {
    await renderHome();
    expect(screen.getByRole('heading', { level: 1, name: 'Книжный квест' })).toBeInTheDocument();
    expect(screen.getAllByRole('heading', { level: 2 }).map((h) => h.textContent)).toEqual([
      'Квесты недели',
      'Последние трофеи',
    ]);
  });

  it('the loaded screen gets the entrance cascade', async () => {
    await renderHome();
    expect(screen.getByRole('main')).toHaveClass('home-cascade');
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
      const item = books[i];
      if (!item) throw new Error(`no row for ${b.title}`);
      expect(item).toHaveTextContent(b.title);
      expect(item).toHaveTextContent(b.author);
      expect(within(item).getByText(`+${b.xp} опыта`)).toHaveClass('sr-only');
    });
  });

  it('a streak that started this week reads in the singular', async () => {
    await renderHome('newbie');
    const streak = screen.getByRole('region', { name: 'Серия' });
    expect(within(streak).getByText('неделя подряд')).toBeInTheDocument();
  });

  describe('empty states', () => {
    it('a new reader gets a call to add the first book instead of counters and streak', async () => {
      await renderHome('empty');
      const start = screen.getByRole('region', { name: 'Начни свой квест' });
      expect(within(start).getByRole('link', { name: 'Добавить книгу' })).toHaveAttribute('href', '/add');
      expect(start).toHaveTextContent('Первая книга сразу даёт медаль «Первая страница» и карточку автора.');
      expect(screen.getByText('Новичок')).toBeInTheDocument();
      expect(screen.queryByRole('list', { name: 'Итоги' })).not.toBeInTheDocument();
      expect(screen.queryByRole('region', { name: 'Серия' })).not.toBeInTheDocument();
      expect(screen.queryByRole('region', { name: 'Последние трофеи' })).not.toBeInTheDocument();
      expect(screen.getByRole('region', { name: 'Квесты недели' })).toBeInTheDocument();
    });

    it('a lost streak offers to light it again', async () => {
      await renderHome('streak-lost');
      const lost = screen.getByRole('region', { name: 'Серия погасла' });
      expect(lost).toHaveTextContent('Одна книга до воскресенья — и огонь загорится снова.');
      expect(within(lost).getByRole('link', { name: 'Зажечь снова' })).toHaveAttribute('href', '/add');
      expect(screen.queryByRole('region', { name: 'Серия' })).not.toBeInTheDocument();
      expect(screen.getByRole('list', { name: 'Итоги' })).toBeInTheDocument();
    });

    it('all quests done: says when new ones come, the quests stay listed', async () => {
      await renderHome('quests-done');
      const done = screen.getByRole('region', { name: 'Все квесты недели выполнены' });
      expect(done).toHaveTextContent('Новые появятся через 5 дней, в понедельник.');
      expect(within(done).getByRole('heading', { level: 3, name: 'Все квесты недели выполнены' })).toBeInTheDocument();
      const quests = within(screen.getByRole('region', { name: 'Квесты недели' })).getAllByRole('listitem');
      expect(quests.every((q) => q.textContent.includes('готово'))).toBe(true);
    });

    it('on Sunday new quests come tomorrow', async () => {
      vi.setSystemTime(new Date(2026, 11, 20));
      await renderHome('quests-done');
      expect(screen.getByRole('region', { name: 'Все квесты недели выполнены' })).toHaveTextContent(
        'Новые появятся завтра, в понедельник.',
      );
    });

    it('on the reset day itself (a summary fetched before midnight) new quests come today', () => {
      render(<QuestsDone resetAt="2026-12-21" today={new Date(2026, 11, 21)} />);
      expect(screen.getByRole('region')).toHaveTextContent('Новые появятся сегодня, в понедельник.');
    });

    it('while quests are open there is no "all done" note', async () => {
      await renderHome();
      expect(screen.queryByRole('region', { name: 'Все квесты недели выполнены' })).not.toBeInTheDocument();
    });
  });

  describe('motion', () => {
    function stubMotion(reduce: boolean) {
      vi.stubGlobal('matchMedia', (query: string) => ({ matches: reduce && query.includes('reduce'), media: query }));
    }

    afterEach(() => {
      vi.unstubAllGlobals();
    });

    it('while numbers count up, they already read as their final values', async () => {
      stubMotion(false);
      const { summary } = await renderHome();
      const level = screen.getByRole('region', { name: 'Уровень' });
      const stats = screen.getByRole('list', { name: 'Итоги' });
      const streak = screen.getByRole('region', { name: 'Серия' });
      expect(within(stats).getAllByText('0')[0]).toHaveAttribute('aria-hidden', 'true');

      expect(within(level).getByText(formatNumber(summary.xp).replace('\u00a0', ' '))).toBeInTheDocument();
      expect(within(level).getByText(`${summary.xpIntoLevel} / 400 XP`)).toBeInTheDocument();
      expect(within(stats).getByText('9')).toBeInTheDocument();
      expect(within(stats).getByText(String(summary.authorCount))).toBeInTheDocument();
      expect(within(stats).getByText('3,1k')).toBeInTheDocument();
      expect(within(streak).getByText('9')).toBeInTheDocument();
    });

    it('with reduced motion shows final values at once, nothing rolls', async () => {
      stubMotion(true);
      await renderHome();
      const stats = screen.getByRole('list', { name: 'Итоги' });
      expect(within(stats).queryAllByText('0')).toHaveLength(0);
      expect(within(stats).getByText('9')).not.toHaveClass('sr-only');
      expect(within(stats).getByText('3,1k')).not.toHaveClass('sr-only');
    });
  });

  describe('loading', () => {
    it('shows a skeleton announced once as "Загружаем прогресс", then the content', async () => {
      renderWithApi(<HomePage />, { api: testApi({ latency: 30 }), route: '/' });
      const status = await screen.findByRole('status');
      // A live region announces its content, so the words are inside it, and nothing busy hides it.
      expect(status).toHaveTextContent('Загружаем прогресс');
      expect(status.closest('[aria-busy="true"]')).toBeNull();
      expect(screen.getAllByRole('status')).toHaveLength(1);
      expect(screen.getByRole('main').querySelector('[aria-busy="true"]')).not.toBeNull();
      expect(screen.queryByRole('region')).not.toBeInTheDocument();
      expect(screen.getByRole('main')).not.toHaveClass('home-cascade');

      expect(await screen.findByRole('region', { name: 'Уровень' })).toBeInTheDocument();
      expect(screen.queryByRole('status')).not.toBeInTheDocument();
      expect(screen.getByRole('main').querySelector('[aria-busy="true"]')).toBeNull();
    });
  });

  describe('load error', () => {
    it('no connection: says so and offers a retry', async () => {
      renderWithApi(<HomePage />, { api: testApi({ fail: new Set(['getSummary']), failWith: 'network' }), route: '/' });
      const alert = await screen.findByRole('alert');
      expect(within(alert).getByRole('heading', { name: 'Не удалось загрузить прогресс' })).toBeInTheDocument();
      expect(alert).toHaveTextContent('Нет связи. Проверь интернет.');
      expect(within(alert).getByRole('button', { name: 'Повторить' })).toBeEnabled();
      expect(alert).toHaveTextContent('Книги и опыт никуда не делись — они хранятся на сервере.');
      expect(screen.getByRole('heading', { level: 1, name: 'Книжный квест' })).toBeInTheDocument();
    });

    it.each(['unavailable', 'server'] as const)('%s: the server did not answer', async (failWith) => {
      renderWithApi(<HomePage />, { api: testApi({ fail: new Set(['getSummary']), failWith }), route: '/' });
      expect(await screen.findByRole('alert')).toHaveTextContent('Сервер не ответил. Попробуй ещё раз.');
    });

    it('retry: the button waits for the answer, then the home screen appears', async () => {
      const real = testApi();
      let answer: (() => void) | null = null;
      let calls = 0;
      const api = {
        ...real,
        getSummary: () => {
          calls += 1;
          if (calls === 1) return Promise.reject(new ApiError('network', 'нет сети'));
          return new Promise<Awaited<ReturnType<typeof real.getSummary>>>((resolve) => {
            answer = () => void real.getSummary().then(resolve);
          });
        },
      };
      const { user } = renderWithApi(<HomePage />, { api, route: '/' });
      await user.click(await screen.findByRole('button', { name: 'Повторить' }));
      const waiting = await screen.findByRole('button', { name: 'Загружаем…' });
      expect(waiting).toBeDisabled();
      answer!();
      expect(await screen.findByText('Уровень 5')).toBeInTheDocument();
      expect(screen.queryByRole('alert')).not.toBeInTheDocument();
      // The focused button is gone; focus lands on the page title instead of the document body.
      expect(screen.getByRole('heading', { level: 1, name: 'Книжный квест' })).toHaveFocus();
    });

    it('a failed refresh keeps the loaded progress and offers a retry', async () => {
      const real = testApi();
      let failing = false;
      const api = {
        ...real,
        getSummary: () => (failing ? Promise.reject(new ApiError('network', 'нет сети')) : real.getSummary()),
      };
      const { user, client } = renderWithApi(<HomePage />, { api, route: '/' });
      await screen.findByRole('region', { name: 'Уровень' });

      failing = true;
      await client.refetchQueries();
      const notice = await screen.findByRole('alert');
      expect(notice).toHaveTextContent('Не удалось обновить прогресс');
      expect(screen.getByRole('region', { name: 'Уровень' })).toBeInTheDocument();
      expect(screen.queryByText('Не удалось загрузить прогресс')).not.toBeInTheDocument();

      failing = false;
      await user.click(within(notice).getByRole('button', { name: 'Повторить' }));
      await vi.waitFor(() => expect(screen.queryByRole('alert')).not.toBeInTheDocument());
      expect(screen.getByRole('region', { name: 'Уровень' })).toBeInTheDocument();
    });

    it('retry that fails again keeps the error and the button', async () => {
      const api = testApi({ fail: new Set(['getSummary']), failWith: 'server' });
      const { user } = renderWithApi(<HomePage />, { api, route: '/' });
      await user.click(await screen.findByRole('button', { name: 'Повторить' }));
      expect(await screen.findByRole('button', { name: 'Повторить' })).toBeEnabled();
      expect(screen.getByRole('alert')).toHaveTextContent('Сервер не ответил');
    });
  });
});
