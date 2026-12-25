// The JSON shapes of docs/api.md (the same as ios/ReadingQuest/Core/API/Contracts.swift).

export const GENRES = ["Фантастика", "Классика", "Роман", "Детектив", "Нон-фикшн", "Поэзия"] as const;
export type Genre = (typeof GENRES)[number];

export interface NewBook {
  title: string;
  author: string;
  pages: number;
  genre: Genre;
  rating: number;
  finishedAt: string;
}

export interface ShelfBook extends NewBook {
  id: string;
}

export interface Book extends ShelfBook {
  xp: number;
}

export type QuestID = "twoBooks" | "newAuthor" | "fiveStars";

export interface Quest {
  id: QuestID;
  title: string;
  goal: number;
  current: number;
  reward: number;
  done: boolean;
}

export interface WeekMark {
  week: string;
  active: boolean;
}

export interface Summary {
  xp: number;
  level: number;
  levelTitle: string;
  xpIntoLevel: number;
  xpPerLevel: number;
  bookCount: number;
  authorCount: number;
  pages: number;
  genreCount: number;
  weekStreak: number;
  recentWeeks: WeekMark[];
  quests: Quest[];
  recentBooks: Book[];
  questsResetAt: string;
}

export interface Reward {
  xp: number;
  levelUp: { level: number; title: string } | null;
  newAuthor: boolean;
  unlocked: string[];
}

export type RarityTone = "common" | "rare" | "epic" | "legendary";

export interface Rarity {
  name: string;
  tone: RarityTone;
  toNext: number;
  nextName: string | null;
  progress: number;
}

export interface AuthorCard {
  key: string;
  name: string;
  count: number;
  rarity: Rarity;
}

export type AchievementID =
  | "first"
  | "worm"
  | "collector"
  | "loyal"
  | "marathon"
  | "omnivore"
  | "heavy"
  | "streak"
  | "legend";

export interface Achievement {
  id: AchievementID;
  name: string;
  description: string;
  current: number;
  goal: number;
  unlocked: boolean;
}

export type ErrorCode = "network" | "unavailable" | "validation" | "not_found" | "server" | "unauthorized";

/** Every failure the API reports: `message` is Russian and may be shown to the reader. */
export class APIError extends Error {
  readonly code: ErrorCode;

  constructor(code: ErrorCode, message: string) {
    super(message);
    this.code = code;
  }
}

export interface BookPreview {
  xp: number;
  newAuthor: boolean;
}
