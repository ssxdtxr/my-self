import type { Achievement, AddBookResult, AuthorCard, BookList, BookPreview, NewBook, Summary } from './contracts';

export interface CallOptions {
  signal?: AbortSignal;
}

/** The operations the UI can call. Both the mock and a future HTTP client implement this. */
export interface QuestApi {
  getSummary(options?: CallOptions): Promise<Summary>;
  listBooks(params?: { query?: string }, options?: CallOptions): Promise<BookList>;
  previewBook(input: NewBook, options?: CallOptions): Promise<BookPreview>;
  addBook(input: NewBook, options?: CallOptions): Promise<AddBookResult>;
  deleteBook(id: string, options?: CallOptions): Promise<void>;
  listAuthors(options?: CallOptions): Promise<AuthorCard[]>;
  listAchievements(options?: CallOptions): Promise<Achievement[]>;
}

export type Operation = keyof QuestApi;
export const OPERATIONS: Operation[] = [
  'getSummary',
  'listBooks',
  'previewBook',
  'addBook',
  'deleteBook',
  'listAuthors',
  'listAchievements',
];
