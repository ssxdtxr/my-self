import type { Genre } from '../contracts';
import { toISODate, type ShelfBook } from './engine/rules';

/**
 * Seed shelves for the mock server. Pick one with `?scenario=` (see ./config.ts) or the dev panel.
 * Each scenario exists to show a state from the canvas mockups.
 */
export const SCENARIOS = ['demo', 'empty', 'newbie', 'streak-lost', 'quests-done', 'legend'] as const;
export type Scenario = (typeof SCENARIOS)[number];

export const SCENARIO_LABELS: Record<Scenario, string> = {
  demo: 'Пример: 9 книг, серия 9 недель',
  empty: 'Пустая полка',
  newbie: 'Одна книга',
  'streak-lost': 'Серия погасла',
  'quests-done': 'Квесты недели выполнены',
  legend: 'Все медали, легендарный автор',
};

type Row = [title: string, author: string, pages: number, genre: Genre, rating: number, daysAgo: number];

const DEMO: Row[] = [
  ['Солярис', 'Станислав Лем', 240, 'Фантастика', 5, 56],
  ['Непобедимый', 'Станислав Лем', 224, 'Фантастика', 4, 49],
  ['Пикник на обочине', 'Аркадий и Борис Стругацкие', 224, 'Фантастика', 5, 42],
  ['Трудно быть богом', 'Аркадий и Борис Стругацкие', 256, 'Фантастика', 5, 35],
  ['Понедельник начинается в субботу', 'Аркадий и Борис Стругацкие', 288, 'Фантастика', 4, 28],
  ['Левая рука тьмы', 'Урсула Ле Гуин', 304, 'Фантастика', 4, 21],
  ['Преступление и наказание', 'Фёдор Достоевский', 672, 'Классика', 4, 14],
  ['Сто лет одиночества', 'Габриэль Гарсиа Маркес', 416, 'Роман', 5, 7],
  ['Мастер и Маргарита', 'Михаил Булгаков', 480, 'Классика', 5, 0],
];

const LEGEND_EXTRA: Row[] = [
  ['Улитка на склоне', 'Аркадий и Борис Стругацкие', 304, 'Фантастика', 5, 1],
  ['Град обреченный', 'Аркадий и Борис Стругацкие', 448, 'Фантастика', 5, 2],
  ['Убийство в «Восточном экспрессе»', 'Агата Кристи', 256, 'Детектив', 4, 3],
  ['Sapiens', 'Юваль Ной Харари', 512, 'Нон-фикшн', 4, 4],
  ['Евгений Онегин', 'Александр Пушкин', 320, 'Поэзия', 5, 5],
];

function rows(scenario: Scenario): Row[] {
  switch (scenario) {
    case 'empty':
      return [];
    case 'newbie':
      return [['Маленький принц', 'Антуан де Сент-Экзюпери', 96, 'Классика', 5, 1]];
    case 'streak-lost':
      // The same shelf, finished three weeks earlier: nothing this week or last week.
      return DEMO.map(([t, a, p, g, r, ago]) => [t, a, p, g, r, ago + 21]);
    case 'quests-done':
      // A second book today, so this week has two books, a new author (Булгаков) and a 5★ book.
      return [...DEMO, ['Собачье сердце', 'Михаил Булгаков', 160, 'Классика', 4, 0]];
    case 'legend':
      return [...DEMO, ...LEGEND_EXTRA];
    case 'demo':
      return DEMO;
  }
}

/** Seed books without XP: the server works it out as if they were added in reading order. */
export function seedBooks(scenario: Scenario, now: Date): ShelfBook[] {
  return rows(scenario).map(([title, author, pages, genre, rating, ago], i) => {
    const d = new Date(now);
    d.setDate(d.getDate() - ago);
    return { id: `${scenario}-${i + 1}`, title, author, pages, genre, rating, finishedAt: toISODate(d) };
  });
}
