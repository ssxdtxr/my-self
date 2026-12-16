/** TanStack Query keys. Invalidate `all` after anything that changes the shelf. */
export const queryKeys = {
  all: ['quest'] as const,
  summary: () => [...queryKeys.all, 'summary'] as const,
  books: (query = '') => [...queryKeys.all, 'books', query] as const,
  authors: () => [...queryKeys.all, 'authors'] as const,
  achievements: () => [...queryKeys.all, 'achievements'] as const,
};
