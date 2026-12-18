import { onlineManager } from '@tanstack/react-query';
import { afterEach, describe, expect, it } from 'vitest';
import { ApiError } from '@/shared/api';
import { createQueryClient } from './query-client';

afterEach(() => {
  onlineManager.setOnline(true);
});

describe('query client', () => {
  it('offline, a query still runs and fails with the network error instead of pausing', async () => {
    onlineManager.setOnline(false);
    const client = createQueryClient();
    const run = client.fetchQuery({
      queryKey: ['offline'],
      queryFn: () => Promise.reject(new ApiError('network', 'нет сети')),
      retry: false,
    });
    await expect(run).rejects.toMatchObject({ code: 'network' });
  });
});
