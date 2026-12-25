// Seed shelves, the same as ios/ReadingQuest/Core/Mock/Scenarios.swift. `demo` backs «Посмотреть на примере»;
// the others exist for the parity tests.

import type { Genre, ShelfBook } from "./contracts.ts";
import { addDays } from "./dates.ts";

type Row = [title: string, author: string, pages: number, genre: Genre, rating: number, daysAgo: number];

const DEMO: Row[] = [
  ["Солярис", "Станислав Лем", 240, "Фантастика", 5, 56],
  ["Непобедимый", "Станислав Лем", 224, "Фантастика", 4, 49],
  ["Пикник на обочине", "Аркадий и Борис Стругацкие", 224, "Фантастика", 5, 42],
  ["Трудно быть богом", "Аркадий и Борис Стругацкие", 256, "Фантастика", 5, 35],
  ["Понедельник начинается в субботу", "Аркадий и Борис Стругацкие", 288, "Фантастика", 4, 28],
  ["Левая рука тьмы", "Урсула Ле Гуин", 304, "Фантастика", 4, 21],
  ["Преступление и наказание", "Фёдор Достоевский", 672, "Классика", 4, 14],
  ["Сто лет одиночества", "Габриэль Гарсиа Маркес", 416, "Роман", 5, 7],
  ["Мастер и Маргарита", "Михаил Булгаков", 480, "Классика", 5, 0],
];

const LEGEND_EXTRA: Row[] = [
  ["Улитка на склоне", "Аркадий и Борис Стругацкие", 304, "Фантастика", 5, 1],
  ["Град обреченный", "Аркадий и Борис Стругацкие", 448, "Фантастика", 5, 2],
  ["Убийство в «Восточном экспрессе»", "Агата Кристи", 256, "Детектив", 4, 3],
  ["Sapiens", "Юваль Ной Харари", 512, "Нон-фикшн", 4, 4],
  ["Евгений Онегин", "Александр Пушкин", 320, "Поэзия", 5, 5],
];

export const SCENARIOS = {
  demo: DEMO,
  empty: [] as Row[],
  newbie: [["Маленький принц", "Антуан де Сент-Экзюпери", 96, "Классика", 5, 1]] as Row[],
  "streak-lost": DEMO.map(([title, author, pages, genre, rating, daysAgo]): Row => [title, author, pages, genre, rating, daysAgo + 21]),
  "quests-done": [...DEMO, ["Собачье сердце", "Михаил Булгаков", 160, "Классика", 4, 0]] as Row[],
  legend: [...DEMO, ...LEGEND_EXTRA],
};

export type ScenarioName = keyof typeof SCENARIOS;

/** Seed books without XP; ids "<prefix>-N". */
export function seedBooks(scenario: ScenarioName, today: string, prefix: string = scenario): ShelfBook[] {
  return SCENARIOS[scenario].map(([title, author, pages, genre, rating, daysAgo], index) => ({
    id: `${prefix}-${index + 1}`,
    title,
    author,
    pages,
    genre,
    rating,
    finishedAt: addDays(today, -daysAgo),
  }));
}
