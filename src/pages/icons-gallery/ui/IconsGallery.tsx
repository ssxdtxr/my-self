import { useEffect, useRef, useState, type ReactNode } from 'react';
import {
  IconAuthors,
  IconAwards,
  IconCheck,
  IconClose,
  IconFlame,
  IconGenre,
  IconLevel,
  IconNewAuthor,
  IconPages,
  IconPlus,
  IconQuest,
  IconSearch,
  IconShelf,
  IconStar,
  IconTrash,
  IconXp,
  MedalBookworm,
  MedalCollector,
  MedalFirstPage,
  MedalHeavyweight,
  MedalLegend,
  MedalLoyal,
  MedalMarathon,
  MedalOmnivore,
  MedalStreak,
  RarityBadge,
  useIconEvent,
  type IconProps,
  type MedalProps,
} from '@/shared/ui/quest-icons';

type Options = { locked: boolean; filled: boolean };
type Entry = {
  component: string;
  label: string;
  medal?: boolean;
  render: (props: IconProps, options: Options) => ReactNode;
};
type Section = { title: string; note: string; entries: Entry[] };

const SECTIONS: Section[] = [
  {
    title: 'Навигация',
    note: 'Вкладки нижнего меню, без подписей',
    entries: [
      { component: 'IconQuest', label: 'Главная / квест', render: (p) => <IconQuest {...p} /> },
      { component: 'IconShelf', label: 'Полка', render: (p) => <IconShelf {...p} /> },
      { component: 'IconAuthors', label: 'Авторы', render: (p) => <IconAuthors {...p} /> },
      { component: 'IconAwards', label: 'Награды', render: (p) => <IconAwards {...p} /> },
    ],
  },
  {
    title: 'Действия',
    note: 'Кнопки и подтверждения',
    entries: [
      { component: 'IconPlus', label: 'Добавить книгу', render: (p) => <IconPlus {...p} /> },
      { component: 'IconClose', label: 'Закрыть', render: (p) => <IconClose {...p} /> },
      { component: 'IconSearch', label: 'Поиск', render: (p) => <IconSearch {...p} /> },
      { component: 'IconTrash', label: 'Удалить', render: (p) => <IconTrash {...p} /> },
      { component: 'IconCheck', label: 'Готово', render: (p) => <IconCheck {...p} /> },
    ],
  },
  {
    title: 'Игровые сущности',
    note: 'Серия, опыт, уровни и метаданные книги',
    entries: [
      { component: 'IconFlame', label: 'Серия', render: (p) => <IconFlame {...p} /> },
      { component: 'IconXp', label: 'Опыт (XP)', render: (p) => <IconXp {...p} /> },
      { component: 'IconLevel', label: 'Уровень', render: (p) => <IconLevel {...p} value={7} /> },
      { component: 'IconNewAuthor', label: 'Новый автор', render: (p) => <IconNewAuthor {...p} /> },
      {
        component: 'IconStar',
        label: 'Оценка',
        render: (p, { filled }) => <IconStar {...p} filled={filled} />,
      },
      { component: 'IconPages', label: 'Страницы', render: (p) => <IconPages {...p} /> },
      { component: 'IconGenre', label: 'Жанр', render: (p) => <IconGenre {...p} /> },
    ],
  },
  {
    title: 'Достижения',
    note: 'Медальоны: «открыта» и «закрыта» отличаются только классом is-locked',
    entries: (
      [
        ['MedalFirstPage', 'Первая страница', MedalFirstPage],
        ['MedalBookworm', 'Книжный червь', MedalBookworm],
        ['MedalCollector', 'Коллекционер', MedalCollector],
        ['MedalLoyal', 'Верный читатель', MedalLoyal],
        ['MedalMarathon', 'Марафонец', MedalMarathon],
        ['MedalOmnivore', 'Всеядный', MedalOmnivore],
        ['MedalHeavyweight', 'Тяжеловес', MedalHeavyweight],
        ['MedalStreak', 'Без пропусков', MedalStreak],
        ['MedalLegend', 'Легенда полки', MedalLegend],
      ] satisfies Array<[string, string, (props: MedalProps) => ReactNode]>
    ).map(([component, label, Medal]): Entry => ({
      component,
      label,
      medal: true,
      render: (p, { locked }) => <Medal {...p} locked={locked} />,
    })),
  },
  {
    title: 'Редкость карточек автора',
    note: 'Одна форма — закладка-самоцвет, сложность растёт',
    entries: (['common', 'rare', 'epic', 'legendary'] as const).map((tone) => ({
      component: `RarityBadge tone="${tone}"`,
      label: { common: 'Обычная', rare: 'Редкая', epic: 'Эпическая', legendary: 'Легендарная' }[tone],
      render: (p: IconProps) => <RarityBadge {...p} tone={tone} />,
    })),
  },
];

const NAV = [
  { key: 'quest', label: 'Главная', Icon: IconQuest },
  { key: 'shelf', label: 'Полка', Icon: IconShelf },
  { key: 'authors', label: 'Авторы', Icon: IconAuthors },
  { key: 'awards', label: 'Награды', Icon: IconAwards },
] as const;

const cx = (...names: Array<string | false | undefined>) => names.filter(Boolean).join(' ');

const glass =
  'rounded-[28px] border border-white/80 bg-white/55 shadow-[0_10px_40px_-18px_rgba(91,61,224,.35)] backdrop-blur-xl';

function StateButton({ children, active, onClick }: { children: ReactNode; active?: boolean; onClick: () => void }) {
  return (
    <button
      type="button"
      aria-pressed={active}
      onClick={onClick}
      className={cx(
        'rounded-full px-3 py-1 text-xs font-semibold transition-colors',
        active ? 'bg-[#7C5CFF] text-white' : 'bg-white/70 text-[#5B3DE0] hover:bg-white',
      )}
    >
      {children}
    </button>
  );
}

function Tile({ entry, options }: { entry: Entry; options: Options }) {
  const [hover, setHover] = useState(false);
  const [pressed, setPressed] = useState(false);
  const small = useIconEvent();
  const large = useIconEvent();
  const pressTimer = useRef<number | undefined>(undefined);
  const wasLocked = useRef(options.locked);

  useEffect(() => () => window.clearTimeout(pressTimer.current), []);

  // Открытие медали в галерее — это событие «медаль открыта».
  const { play: playSmall } = small;
  const { play: playLarge } = large;
  useEffect(() => {
    if (entry.medal && wasLocked.current && !options.locked) {
      playSmall();
      playLarge();
    }
    wasLocked.current = options.locked;
  }, [entry.medal, options.locked, playSmall, playLarge]);

  const press = () => {
    setPressed(true);
    window.clearTimeout(pressTimer.current);
    pressTimer.current = window.setTimeout(() => setPressed(false), 220);
  };

  const state = cx(hover && 'is-hover', pressed && 'is-active');

  return (
    <article className={cx(glass, 'flex flex-col gap-3 p-4')}>
      <div className="flex items-end gap-5 text-[#1B1433]">
        <div className="grid size-10 place-items-center rounded-2xl bg-white/80">
          {entry.render({ size: 24, className: state, ref: small.ref }, options)}
        </div>
        {entry.render({ size: 64, className: state, ref: large.ref }, options)}
      </div>
      <div>
        <p className="text-sm font-semibold text-[#1B1433]">{entry.label}</p>
        <code className="text-[11px] text-[#1B1433]/55">{entry.component}</code>
      </div>
      <div className="flex flex-wrap gap-1.5">
        <StateButton active={hover} onClick={() => setHover((value) => !value)}>
          hover
        </StateButton>
        <StateButton onClick={press}>press</StateButton>
        <StateButton
          onClick={() => {
            small.play();
            large.play();
          }}
        >
          event
        </StateButton>
      </div>
    </article>
  );
}

export function IconsGallery() {
  const [locked, setLocked] = useState(true);
  const [filled, setFilled] = useState(true);
  const [tab, setTab] = useState<(typeof NAV)[number]['key']>('quest');
  const options = { locked, filled };

  return (
    <div className="relative min-h-screen overflow-hidden bg-white text-[#1B1433]">
      <div aria-hidden="true" className="pointer-events-none fixed inset-0">
        <div className="absolute -top-24 -left-20 size-96 rounded-full bg-[#7C5CFF]/20 blur-3xl" />
        <div className="absolute top-1/3 -right-24 size-96 rounded-full bg-[#FF6B8B]/18 blur-3xl" />
        <div className="absolute bottom-0 left-1/4 size-80 rounded-full bg-[#FFC861]/25 blur-3xl" />
        <div className="absolute bottom-1/3 left-[-6rem] size-72 rounded-full bg-[#22B585]/12 blur-3xl" />
      </div>

      <main className="relative mx-auto flex max-w-6xl flex-col gap-10 px-4 py-10 sm:px-8">
        <header className="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <p className="text-xs font-bold tracking-[.2em] text-[#7C5CFF] uppercase">Книжный квест</p>
            <h1 className="mt-1 text-3xl font-extrabold">Анимируемые иконки</h1>
            <p className="mt-2 max-w-xl text-sm text-[#1B1433]/65">
              Объёмная глина: свет сверху слева, тёмная грань-толщина, мягкая тень. Слева размер 24 (без деталей),
              справа 64 (с деталями). Наведите на панель вкладок ниже: там состояния включаются родительскими классами.
            </p>
          </div>
          <div className={cx(glass, 'flex flex-wrap items-center gap-2 p-2')}>
            <StateButton active={locked} onClick={() => setLocked(true)}>
              медали закрыты
            </StateButton>
            <StateButton active={!locked} onClick={() => setLocked(false)}>
              открыты
            </StateButton>
            <span className="mx-1 h-5 w-px bg-[#1B1433]/10" />
            <StateButton active={filled} onClick={() => setFilled((value) => !value)}>
              звезда заполнена
            </StateButton>
          </div>
        </header>

        <section aria-label="Демо нижнего меню" className="flex justify-center">
          <nav className={cx(glass, 'flex gap-1 p-2')}>
            {NAV.map(({ key, label, Icon }) => (
              <button
                key={key}
                type="button"
                aria-label={label}
                aria-current={tab === key ? 'page' : undefined}
                onClick={() => setTab(key)}
                className={cx(
                  'tab grid size-14 place-items-center rounded-full transition-colors',
                  tab === key ? 'on bg-white text-[#5B3DE0] shadow-sm' : 'text-[#1B1433]/60',
                )}
              >
                <Icon size={26} className={tab === key ? undefined : 'is-muted'} />
              </button>
            ))}
          </nav>
        </section>

        {SECTIONS.map((section) => (
          <section key={section.title} className="flex flex-col gap-4">
            <div>
              <h2 className="text-lg font-bold">{section.title}</h2>
              <p className="text-sm text-[#1B1433]/60">{section.note}</p>
            </div>
            <div className="grid grid-cols-[repeat(auto-fill,minmax(210px,1fr))] gap-4">
              {section.entries.map((entry) => (
                <Tile key={entry.component} entry={entry} options={options} />
              ))}
            </div>
          </section>
        ))}
      </main>
    </div>
  );
}
