import { describe, expect, it } from 'vitest';
import { DEFAULT_MOCK_CONFIG, mockConfigToSearch, parseMockConfig } from './config';

describe('parseMockConfig', () => {
  it('falls back to the defaults for an empty or unknown query', () => {
    expect(parseMockConfig('')).toEqual(DEFAULT_MOCK_CONFIG);
    expect(parseMockConfig('?scenario=nope&latency=-5&failWith=boom')).toEqual(DEFAULT_MOCK_CONFIG);
  });

  it('reads scenario, latency, failures and persistence', () => {
    const c = parseMockConfig('?scenario=empty&latency=0&fail=addBook,nope,getSummary&failWith=network&persist=0');
    expect(c.scenario).toBe('empty');
    expect(c.latency).toBe(0);
    expect([...c.fail]).toEqual(['addBook', 'getSummary']);
    expect(c.failWith).toBe('network');
    expect(c.persist).toBe(false);
  });

  it('fail=all breaks every operation', () => {
    expect(parseMockConfig('?fail=all').fail.size).toBe(7);
  });

  it('round-trips through the URL', () => {
    const c = parseMockConfig('?scenario=legend&latency=1200&fail=deleteBook&failWith=server&persist=0');
    expect(parseMockConfig(mockConfigToSearch(c))).toEqual(c);
  });
});
