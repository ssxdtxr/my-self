import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { renderWithApi, testApi } from '@/shared/lib/testing';
import { HomePage } from './HomePage';

describe('HomePage (walking skeleton)', () => {
  it('shows the level and streak from the API', async () => {
    renderWithApi(<HomePage />);
    expect(screen.getByRole('status')).toHaveTextContent('Загружаем полку');
    expect(await screen.findByText('Уровень 5')).toBeInTheDocument();
    expect(screen.getByText(/Серия: 9 нед/)).toBeInTheDocument();
  });

  it('shows the empty state for an empty shelf', async () => {
    renderWithApi(<HomePage />, { api: testApi({ scenario: 'empty' }) });
    expect(await screen.findByText(/Полка пуста/)).toBeInTheDocument();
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
