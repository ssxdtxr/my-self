import { act, renderHook, waitFor } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { prefersReducedMotion, useCountUp } from './motion';

/** A matchMedia stub whose "reduce" answer can be flipped later, notifying listeners like a browser. */
function stubMotion(reduce: boolean) {
  const listeners = new Set<() => void>();
  const state = { reduce };
  vi.stubGlobal('matchMedia', (query: string) => ({
    get matches() {
      return state.reduce && query.includes('reduce');
    },
    media: query,
    addEventListener: (_: string, fn: () => void) => listeners.add(fn),
    removeEventListener: (_: string, fn: () => void) => listeners.delete(fn),
  }));
  return (next: boolean) => {
    state.reduce = next;
    listeners.forEach((fn) => fn());
  };
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('prefersReducedMotion', () => {
  it('follows the media query', () => {
    stubMotion(true);
    expect(prefersReducedMotion()).toBe(true);
    stubMotion(false);
    expect(prefersReducedMotion()).toBe(false);
  });

  it('means no motion where the environment cannot tell (jsdom, old browsers)', () => {
    vi.stubGlobal('matchMedia', undefined);
    expect(prefersReducedMotion()).toBe(true);
  });
});

describe('useCountUp', () => {
  it('rolls from zero up to the target', async () => {
    stubMotion(false);
    const { result } = renderHook(() => useCountUp(240, 120));
    expect(result.current).toBe(0);
    await waitFor(() => expect(result.current).toBe(240));
  });

  it('rolls from the previous value when the target changes', async () => {
    stubMotion(false);
    const { result, rerender } = renderHook(({ to }) => useCountUp(to, 120), { initialProps: { to: 100 } });
    await waitFor(() => expect(result.current).toBe(100));
    const seen: number[] = [];
    rerender({ to: 300 });
    await waitFor(() => {
      seen.push(result.current);
      expect(result.current).toBe(300);
    });
    expect(Math.min(...seen)).toBeGreaterThanOrEqual(100);
  });

  it('shows the target at once with reduced motion', () => {
    stubMotion(true);
    const { result, rerender } = renderHook(({ to }) => useCountUp(to, 120), { initialProps: { to: 240 } });
    expect(result.current).toBe(240);
    act(() => rerender({ to: 300 }));
    expect(result.current).toBe(300);
  });

  it('keeps the shown value when reduced motion is switched off later', async () => {
    const setReduce = stubMotion(true);
    const { result, rerender } = renderHook(({ to }) => useCountUp(to, 120), { initialProps: { to: 240 } });
    act(() => rerender({ to: 300 }));
    act(() => setReduce(false));
    rerender({ to: 300 });
    expect(result.current).toBe(300);
    // And it animates again from there.
    rerender({ to: 400 });
    await waitFor(() => expect(result.current).toBe(400));
  });
});
