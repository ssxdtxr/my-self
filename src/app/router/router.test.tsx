import { createMemoryHistory, RouterProvider } from '@tanstack/react-router';
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { renderWithApi, testApi } from '@/shared/lib/testing';
import { createAppRouter } from './router';

function renderAt(url: string, api = testApi()) {
  const router = createAppRouter({ history: createMemoryHistory({ initialEntries: [url] }) });
  const rendered = renderWithApi(<RouterProvider router={router} />, { api });
  return { ...rendered, router };
}

const tab = (name: string) => screen.getByRole('link', { name });

describe('app routes and tab bar', () => {
  it('opens the home screen at / with the home tab marked current', async () => {
    renderAt('/');
    expect(await screen.findByRole('heading', { name: 'Книжный квест' })).toBeInTheDocument();
    expect(tab('Главная')).toHaveAttribute('aria-current', 'page');
    expect(tab('Полка')).not.toHaveAttribute('aria-current');
  });

  it.each([
    ['Полка', '/shelf'],
    ['Авторы', '/authors'],
    ['Награды', '/awards'],
  ])('the %s tab opens a "coming soon" placeholder at %s', async (name, path) => {
    const { user, router } = renderAt('/');
    await screen.findByRole('heading', { name: 'Книжный квест' });
    await user.click(tab(name));
    expect(await screen.findByRole('heading', { name })).toBeInTheDocument();
    expect(screen.getByText('Скоро здесь появится')).toBeInTheDocument();
    expect(router.state.location.pathname).toBe(path);
    expect(tab(name)).toHaveAttribute('aria-current', 'page');
  });

  it('the plus button opens the add-book placeholder', async () => {
    const { user, router } = renderAt('/');
    await user.click(await screen.findByRole('link', { name: 'Добавить прочитанную книгу' }));
    expect(await screen.findByRole('heading', { name: 'Новая книга' })).toBeInTheDocument();
    expect(router.state.location.pathname).toBe('/add');
  });

  it('keeps the mock parameters in the URL while moving around', async () => {
    const { user, router } = renderAt('/?scenario=empty&latency=0&fail=addBook');
    await user.click(await screen.findByRole('link', { name: 'Полка' }));
    await screen.findByRole('heading', { name: 'Полка' });
    expect(router.state.location.search).toEqual({ scenario: 'empty', latency: '0', fail: 'addBook' });
    await user.click(screen.getByRole('link', { name: 'На главную' }));
    await screen.findByRole('heading', { name: 'Книжный квест' });
    expect(router.state.location.href).toBe('/?scenario=empty&latency=0&fail=addBook');
  });

  it('shows a way home for an unknown path', async () => {
    const { user, router } = renderAt('/nowhere');
    expect(await screen.findByRole('heading', { name: 'Такой страницы нет' })).toBeInTheDocument();
    await user.click(screen.getByRole('link', { name: 'На главную' }));
    await screen.findByRole('heading', { name: 'Книжный квест' });
    expect(router.state.location.pathname).toBe('/');
  });

  it('the tab bar works while the home screen is still loading', async () => {
    const { user, router } = renderAt('/', testApi({ latency: 10_000 }));
    expect(await screen.findByRole('status')).toHaveTextContent('Загружаем прогресс');
    await user.click(tab('Полка'));
    expect(await screen.findByRole('heading', { name: 'Полка' })).toBeInTheDocument();
    expect(router.state.location.pathname).toBe('/shelf');
  });

  it('the tab bar keeps working when the home screen failed to load', async () => {
    const { user, router } = renderAt('/', testApi({ fail: new Set(['getSummary']) }));
    expect(await screen.findByRole('alert')).toBeInTheDocument();
    await user.click(tab('Полка'));
    expect(await screen.findByRole('heading', { name: 'Полка' })).toBeInTheDocument();
    expect(router.state.location.pathname).toBe('/shelf');
  });
});
