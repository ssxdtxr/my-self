import { render, screen, waitFor } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { CountUp } from './CountUp';

function stubMotion(reduce: boolean) {
  vi.stubGlobal('matchMedia', (query: string) => ({ matches: reduce && query.includes('reduce'), media: query }));
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('CountUp', () => {
  it('gives assistive tech only the final value while the number rolls', async () => {
    stubMotion(false);
    render(<p data-testid="n">{<CountUp value={1240} format={(n) => `${n} XP`} duration={120} />}</p>);
    expect(screen.getByText('1240 XP')).not.toHaveAttribute('aria-hidden');
    expect(screen.getByText('0 XP')).toHaveAttribute('aria-hidden', 'true');
    await waitFor(() => expect(screen.getByTestId('n')).toHaveTextContent(/^1240 XP$/));
  });

  it('renders the plain final value with reduced motion', () => {
    stubMotion(true);
    render(<p data-testid="n">{<CountUp value={9} />}</p>);
    expect(screen.getByTestId('n').innerHTML).toBe('9');
  });
});
