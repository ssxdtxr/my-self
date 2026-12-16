import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterEach, beforeEach, vi } from 'vitest';
import { TEST_NOW } from '@/shared/lib/testing';

// "Today" is Wednesday 16 December 2026 in every test; only Date is faked, timers stay real.
beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(TEST_NOW);
});

afterEach(() => {
  cleanup();
  localStorage.clear();
  vi.useRealTimers();
});
