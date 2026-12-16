import { useId, type CSSProperties, type ReactNode, type SVGProps } from 'react';

/**
 * «Книжный квест» — анимируемые иконки в стиле «объёмная глина».
 *
 * Правила набора:
 * - сетка 24×24, предмет в поле 2px, мягкая тень-эллипс может уходить ниже;
 * - каждый предмет — залитые формы: градиент «свет сверху слева», тёмная грань-толщина
 *   со сдвигом вниз и белый блик (`.i-hl`);
 * - градиенты лежат в `<defs>` каждой иконки, id уникальны (`useId`), поэтому одинаковые иконки
 *   на одной странице друг другу не мешают; `<mask>`, `<filter>`, `<clipPath>` не используются;
 * - каждая подвижная часть — отдельная `<g class="i-…">` с `transform-box` и `transform-origin`
 *   в инлайновом стиле; в покое ни одна группа не трансформирована (статичные сдвиги граней
 *   стоят только на `path`/`rect`, не на группах);
 * - линии для прорисовки — `<path pathLength="1">`;
 * - мелкие детали лежат в `.i-detail` и скрываются на `is-sm` (меньше 32px).
 *
 * Анимации — в `icons-motion.css`.
 */

export type IconDetail = 'sm' | 'lg';
export type IconProps = Omit<SVGProps<SVGSVGElement>, 'children'> & {
  size?: number;
  /** Уровень детализации. По умолчанию `lg` от 32px, иначе `sm`. */
  detail?: IconDetail;
};
export type MedalProps = IconProps & { locked?: boolean };
export type RarityTone = 'common' | 'rare' | 'epic' | 'legendary';

const cx = (...names: Array<string | false | undefined>) => names.filter(Boolean).join(' ');

/** Ось движения части: по умолчанию от собственной рамки (`fill-box`). */
const o = (origin: string, box: 'fill-box' | 'view-box' = 'fill-box'): CSSProperties => ({
  transformBox: box,
  transformOrigin: origin,
});

/* ───────────────────────────── Материалы ───────────────────────────── */

/** v — фиолетовый, p — розовый, m — мята, g — золото, w — бумага, n — серый, f — пламя, d — тёмный, c — монета, s — тень. */
type Material = 'v' | 'p' | 'm' | 'g' | 'w' | 'n' | 'f' | 'd' | 'c' | 's';
type Paint = Record<Material, string>;

/** Тёмная грань (толщина) для каждого материала. */
const SIDE = {
  v: '#4A2FC4',
  p: '#D93F68',
  m: '#178F68',
  g: '#D98A14',
  w: '#C9BBFF',
  n: '#9A92B5',
} as const;

const INK = '#1B1433';
/** Сплошные цвета для прямых линий: градиент по рамке объекта на линии нулевой высоты не рисуется. */
const VIOLET = '#7C5CFF';
const GOLD = '#F5B33A';
const WHITE = '#fff';

type Stop = readonly [offset: number, color: string];
const LINEAR_KEYS = ['v', 'p', 'm', 'g', 'w', 'n', 'f', 'd'] as const;
const LINEAR: Record<(typeof LINEAR_KEYS)[number], { stops: readonly Stop[]; vertical?: boolean }> = {
  v: {
    stops: [
      [0, '#B9A5FF'],
      [1, '#6345EC'],
    ],
  },
  p: {
    stops: [
      [0, '#FFB4C4'],
      [1, '#EE4F78'],
    ],
  },
  m: {
    stops: [
      [0, '#86EAC7'],
      [1, '#1D9F74'],
    ],
  },
  g: {
    stops: [
      [0, '#FFE9B0'],
      [1, '#F5A524'],
    ],
  },
  w: {
    stops: [
      [0, '#FFFFFF'],
      [1, '#E2D9FF'],
    ],
    vertical: true,
  },
  n: {
    stops: [
      [0, '#F4F1FB'],
      [1, '#B1A9C8'],
    ],
  },
  f: {
    stops: [
      [0, '#FFD66E'],
      [0.55, '#FF9A6B'],
      [1, '#F2577F'],
    ],
    vertical: true,
  },
  d: {
    stops: [
      [0, '#6E52F0'],
      [1, '#2E1C8F'],
    ],
  },
};

function Materials({ id }: { id: (key: Material) => string }) {
  return (
    <defs>
      {LINEAR_KEYS.map((key) => (
        <linearGradient key={key} id={id(key)} x1="0" y1="0" x2={LINEAR[key].vertical ? 0 : 0.75} y2="1">
          {LINEAR[key].stops.map(([offset, color]) => (
            <stop key={offset} offset={offset} stopColor={color} />
          ))}
        </linearGradient>
      ))}
      <radialGradient id={id('c')} cx=".36" cy=".3" r=".8">
        <stop offset="0" stopColor="#FFF4CF" />
        <stop offset=".55" stopColor="#FFC861" />
        <stop offset="1" stopColor="#E3921C" />
      </radialGradient>
      <radialGradient id={id('s')} cx=".5" cy=".5" r=".5">
        <stop offset="0" stopColor={INK} stopOpacity=".24" />
        <stop offset="1" stopColor={INK} stopOpacity="0" />
      </radialGradient>
    </defs>
  );
}

/** Белый блик: короткий мазок света на верхней левой грани. */
const Hl = ({ d, opacity = 0.65, width = 1 }: { d: string; opacity?: number; width?: number }) => (
  <path
    className="i-hl"
    d={d}
    fill="none"
    stroke={WHITE}
    strokeOpacity={opacity}
    strokeWidth={width}
    strokeLinecap="round"
  />
);

/** Мягкая тень под предметом. */
const Shadow = ({
  p,
  cx: x = 12,
  cy = 22.2,
  rx = 8,
  ry = 1.4,
}: {
  p: Paint;
  cx?: number;
  cy?: number;
  rx?: number;
  ry?: number;
}) => <ellipse className="i-shadow" cx={x} cy={cy} rx={rx} ry={ry} fill={p.s} />;

/** Форма с толщиной: тёмная копия со сдвигом вниз, сверху — лицевая сторона. */
const Solid = ({ d, fill, side, depth = 0.9 }: { d: string; fill: string; side: string; depth?: number }) => (
  <>
    <path d={d} fill={side} transform={`translate(0 ${depth})`} />
    <path d={d} fill={fill} />
  </>
);

const round = (value: number) => Number(value.toFixed(2));
function starPath(x: number, y: number, outer: number, inner: number, points = 5) {
  const step = Math.PI / points;
  const coords = Array.from({ length: points * 2 }, (_, index) => {
    const radius = index % 2 === 0 ? outer : inner;
    const angle = -Math.PI / 2 + index * step;
    return `${round(x + radius * Math.cos(angle))} ${round(y + radius * Math.sin(angle))}`;
  });
  return `M${coords.join('L')}Z`;
}

type BaseProps = IconProps & { name: string; children: (paint: Paint) => ReactNode };

function IconBase({ name, size = 22, detail, className, children, ...rest }: BaseProps) {
  const uid = useId().replace(/[^a-zA-Z0-9_-]/g, '');
  const id = (key: Material) => `qi-${name}-${uid}-${key}`;
  const url = (key: Material) => `url(#${id(key)})`;
  const paint: Paint = {
    v: url('v'),
    p: url('p'),
    m: url('m'),
    g: url('g'),
    w: url('w'),
    n: url('n'),
    f: url('f'),
    d: url('d'),
    c: url('c'),
    s: url('s'),
  };
  const level = detail ?? (size >= 32 ? 'lg' : 'sm');
  return (
    <svg
      aria-hidden="true"
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      strokeLinecap="round"
      strokeLinejoin="round"
      overflow="visible"
      {...rest}
      className={cx('qi', `qi-${name}`, `is-${level}`, className)}
    >
      <Materials id={id} />
      {children(paint)}
    </svg>
  );
}

/* ───────────────────────────── Навигация ───────────────────────────── */

/** Компас-шайба: северная половина стрелки — остриё, южная — ляссе с вырезом. */
export const IconQuest = (props: IconProps) => (
  <IconBase name="quest" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={8} />
        <g className="i-ring" style={o('50% 50%')}>
          <circle cx="12" cy="12.4" r="8.6" fill={SIDE.v} />
          <circle cx="12" cy="11.5" r="8.6" fill={p.v} />
          <circle cx="12" cy="11.5" r="6.6" fill={p.w} />
          <Hl d="M5.6 8.4a7.4 7.4 0 0 1 3.6-3.6" />
        </g>
        <g className="i-needle" style={o('12px 11.5px', 'view-box')}>
          <path d="M13.77 13.27 9.53 17.51 9.17 14.33 5.99 13.97 10.23 9.73Z" fill={p.v} />
          <path d="M16.24 7.26 13.77 13.27 10.23 9.73Z" fill={p.p} />
          <circle cx="12" cy="11.5" r="1.1" fill={p.g} />
        </g>
      </>
    )}
  </IconBase>
);

/** Полка: три корешка на золотой доске, правый прислонился к соседу. */
export const IconShelf = (props: IconProps) => (
  <IconBase name="shelf" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cy={22.1} rx={10} ry={1.5} />
        <g className="i-spine-a" style={o('50% 100%')}>
          <rect x="3.6" y="8.5" width="4" height="10.4" rx="1.3" fill={p.p} />
          <Hl d="M4.75 10v7" />
        </g>
        <g className="i-spine-b" style={o('50% 100%')}>
          <rect x="8.6" y="3.6" width="4.6" height="15.3" rx="1.4" fill={p.v} />
          <rect x="8.6" y="7.2" width="4.6" height="1.4" fill={WHITE} opacity=".55" />
          <Hl d="M9.9 5v12" />
        </g>
        <g className="i-spine-c" style={o('42% 100%')}>
          <path d="M16.4 18.9 20.2 17.8 17.2 7.3 13.6 8.4Z" fill={p.m} stroke={p.m} strokeWidth=".6" />
          <Hl d="m15 9.4 2.4 8.3" opacity={0.55} />
        </g>
        <g className="i-plank">
          <rect x="2.5" y="19.3" width="19" height="2.2" rx="1.1" fill={SIDE.g} />
          <rect x="2.5" y="18.6" width="19" height="2.2" rx="1.1" fill={p.g} />
        </g>
      </>
    )}
  </IconBase>
);

const QUILL_LEAF = 'M21 3c-3.5 1.5-4.5 5.5-4 10 3-1 4-4.5 4-10Z';

/** Авторы: коллекционная карточка с портретом и подписью, за ней перо. */
export const IconAuthors = (props: IconProps) => (
  <IconBase name="authors" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={8.5} />
        <g className="i-card" style={o('50% 100%')}>
          <rect x="3" y="3.9" width="11.4" height="17.4" rx="2.2" fill={SIDE.v} />
          <rect x="3" y="3" width="11.4" height="17.4" rx="2.2" fill={p.v} />
          <circle cx="8.7" cy="8.3" r="2.3" fill={p.w} />
          <path d="M5.4 15.3a3.3 3.3 0 0 1 6.6 0Z" fill={p.w} />
          <path
            className="i-caption"
            pathLength={1}
            d="M6.2 17.9h5"
            stroke={WHITE}
            strokeOpacity=".8"
            strokeWidth="1.3"
          />
          <Hl d="M4.3 6.4V5.4a1.2 1.2 0 0 1 1.2-1.2h2.6" />
        </g>
        <g className="i-quill" style={o('0% 100%')}>
          <path d={QUILL_LEAF} fill={p.p} />
          <path d="M20.4 4.4 17.4 12.4" stroke={WHITE} strokeOpacity=".7" strokeWidth=".8" />
          <path d="m17 13-1 5" stroke={SIDE.v} strokeWidth="1.3" />
        </g>
      </>
    )}
  </IconBase>
);

/** Награды: золотая медаль со звездой на двух лентах-ляссе. */
export const IconAwards = (props: IconProps) => (
  <IconBase name="awards" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cy={22.3} rx={6} ry={1.2} />
        <g className="i-ribbon" style={o('50% 0%')}>
          <path d="M8.6 13.5 7.6 21.2l2.6-1.6 1.8 2V14Z" fill={p.p} />
          <path d="M15.4 13.5l1 7.7-2.6-1.6-1.8 2V14Z" fill={p.v} />
        </g>
        <g className="i-medal" style={o('50% 50%')}>
          <circle cx="12" cy="10.3" r="7" fill={SIDE.g} />
          <circle cx="12" cy="9.5" r="7" fill={p.c} />
          <circle cx="12" cy="9.5" r="5" stroke="#E3921C" strokeOpacity=".5" strokeWidth=".8" />
          <path d={starPath(12, 9.8, 3.2, 1.35)} fill={WHITE} opacity=".92" />
          <Hl d="M7.6 6.6a5.2 5.2 0 0 1 3-2.4" opacity={0.85} />
          <circle
            className="i-glint"
            cx="12"
            cy="9.5"
            r="6.2"
            pathLength={1}
            strokeDasharray="0.12 0.88"
            strokeDashoffset={0.45}
            stroke={WHITE}
            strokeWidth={1.2}
            opacity={0}
          />
        </g>
        <g className="i-burst" opacity={0} style={o('12px 9.5px', 'view-box')}>
          <path d={starPath(4.2, 3.6, 1.4, 0.45, 4)} fill={p.g} />
          <path d={starPath(19.8, 3.6, 1.4, 0.45, 4)} fill={p.g} />
          <path d={starPath(3.2, 11, 1.1, 0.35, 4)} fill={p.p} />
          <path d={starPath(20.8, 11, 1.1, 0.35, 4)} fill={p.v} />
        </g>
      </>
    )}
  </IconBase>
);

/* ───────────────────────────── Действия ───────────────────────────── */

/** Добавить: объёмный плюс; в событии раскрывается в книгу. */
export const IconPlus = (props: IconProps) => (
  <IconBase name="plus" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={7} />
        <g className="i-pages" opacity={0}>
          <g className="i-page-l" style={o('100% 50%')}>
            <path d="M12 7.5C10 6 7 6 3.5 6.8v11.2c3.5-.8 6.5-.8 8.5.5Z" fill={p.w} stroke={SIDE.w} strokeWidth=".8" />
          </g>
          <g className="i-page-r" style={o('0% 50%')}>
            <path
              d="M12 7.5c2-1.5 5-1.5 8.5-.7v11.2c-3.5-.8-6.5-.8-8.5.5Z"
              fill={p.w}
              stroke={SIDE.w}
              strokeWidth=".8"
            />
          </g>
        </g>
        <g className="i-bar-v" style={o('50% 50%')}>
          <Solid d="M9.6 6a2.4 2.4 0 0 1 4.8 0v12a2.4 2.4 0 0 1-4.8 0Z" fill={p.v} side={SIDE.v} />
          <Hl d="M11 5.6v3" />
        </g>
        <g className="i-bar-h" style={o('50% 50%')}>
          <Solid d="M6 9.6h12a2.4 2.4 0 0 1 0 4.8H6a2.4 2.4 0 0 1 0-4.8Z" fill={p.v} side={SIDE.v} />
          <Hl d="M5.4 11h3" />
        </g>
      </>
    )}
  </IconBase>
);

/** Закрыть: две розовые створки крест-накрест. */
export const IconClose = (props: IconProps) => (
  <IconBase name="close" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={6.5} ry={1.2} />
        <g className="i-arm-a" style={o('50% 50%')}>
          <path d="m6.5 6.5 11 11" stroke={SIDE.p} strokeWidth="4.2" transform="translate(0 .9)" />
          <path pathLength={1} d="m6.5 6.5 11 11" stroke={p.p} strokeWidth="4.2" />
          <Hl d="m6.4 5.9 2 2" />
        </g>
        <g className="i-arm-b" style={o('50% 50%')}>
          <path d="M17.5 6.5 6.5 17.5" stroke={SIDE.p} strokeWidth="4.2" transform="translate(0 .9)" />
          <path pathLength={1} d="M17.5 6.5 6.5 17.5" stroke={p.p} strokeWidth="4.2" />
          <Hl d="m16.4 6.4 1-1" />
        </g>
      </>
    )}
  </IconBase>
);

/** Поиск: стеклянная лупа с золотой ручкой над двумя «словами» строки. */
export const IconSearch = (props: IconProps) => (
  <IconBase name="search" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cy={22.4} rx={8} ry={1.2} />
        <path className="i-line" pathLength={1} d="M3.4 20.7h6" stroke={VIOLET} strokeWidth="2.2" />
        <path className="i-line-2" pathLength={1} d="M11.8 20.7H14" stroke={VIOLET} strokeWidth="2.2" />
        <g className="i-lens" style={o('40% 40%')}>
          <path d="m14.6 13.6 4.7 4.7" stroke={SIDE.g} strokeWidth="3.2" transform="translate(0 .8)" />
          <path d="m14.6 13.6 4.7 4.7" stroke={p.g} strokeWidth="3.2" />
          <circle cx="10.5" cy="9.5" r="5.4" fill={p.w} fillOpacity=".75" />
          <circle cx="10.5" cy="10.3" r="5.4" stroke={SIDE.v} strokeWidth="2.4" />
          <circle cx="10.5" cy="9.5" r="5.4" stroke={p.v} strokeWidth="2.4" />
          <Hl d="M7.6 8.2a3.4 3.4 0 0 1 2.2-2.1" width={1.2} opacity={0.9} />
        </g>
      </>
    )}
  </IconBase>
);

/** Удалить: розовая корзина, на ней страница с загнутым уголком. */
export const IconTrash = (props: IconProps) => (
  <IconBase name="trash" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={7} />
        <g className="i-bin" style={o('50% 100%')}>
          <Solid d="M6 8.8h12l-1 11.5a1 1 0 0 1-1 .9H8a1 1 0 0 1-1-.9Z" fill={p.p} side={SIDE.p} />
          <Hl d="m7.6 10.6.7 8" opacity={0.55} />
        </g>
        <g className="i-page" style={o('50% 50%')}>
          <path d="M9.5 11.2H13l1.5 1.5v5.6h-5Z" fill={p.w} />
          <path d="M13 11.2v1.5h1.5Z" fill={SIDE.w} />
          <path className="i-detail" d="M10.6 14.2h2.6M10.6 16.1h2" stroke={SIDE.w} strokeWidth=".9" />
        </g>
        <g className="i-lid" style={o('100% 100%')}>
          <path d="M10.3 6V4.9a1 1 0 0 1 1-1h1.4a1 1 0 0 1 1 1V6" stroke={p.d} strokeWidth="1.4" />
          <rect x="4" y="6.8" width="16" height="2.4" rx="1.2" fill={SIDE.p} />
          <rect x="4" y="5.9" width="16" height="2.4" rx="1.2" fill={p.p} />
          <Hl d="M5.6 6.9h4" opacity={0.7} />
        </g>
      </>
    )}
  </IconBase>
);

const BOOKMARK = 'M7 4.2A1.2 1.2 0 0 1 8.2 3h7.6A1.2 1.2 0 0 1 17 4.2V20.4L12 16.7l-5 3.7Z';

/** Готово: мятная закладка с белой галочкой. */
export const IconCheck = (props: IconProps) => (
  <IconBase name="check" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={6} ry={1.2} />
        <g className="i-ribbon" style={o('50% 0%')}>
          <Solid d={BOOKMARK} fill={p.m} side={SIDE.m} />
          <Hl d="M8.4 5v9" opacity={0.55} />
          <path className="i-tick" pathLength={1} d="m9.3 10 2 2 3.5-3.8" stroke={WHITE} strokeWidth="2" />
        </g>
      </>
    )}
  </IconBase>
);

/* ─────────────────────────── Игровые сущности ─────────────────────────── */

const FLAME_BOOK =
  'M2.6 15.3c3.2-1.1 6.8-.9 9.4 1 2.6-1.9 6.2-2.1 9.4-1v4.9c-3.2-1.1-6.8-.9-9.4 1-2.6-1.9-6.2-2.1-9.4-1Z';

/** Серия: пламя свечи над раскрытой книгой. */
export const IconFlame = (props: IconProps) => (
  <IconBase name="flame" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cy={21.9} rx={9.5} ry={1.5} />
        <g className="i-book" style={o('50% 100%')}>
          <path d={FLAME_BOOK} fill={p.v} transform="translate(0 .9)" />
          <path d={FLAME_BOOK} fill={p.w} />
          <path d="M12 16.3v4.9" stroke={SIDE.w} strokeWidth=".9" />
          <path
            className="i-detail"
            d="M4.6 17.4c1.8-.4 3.6-.3 5.2.4M14.2 17.8c1.6-.7 3.4-.8 5.2-.4"
            stroke={SIDE.w}
            strokeWidth=".8"
          />
        </g>
        <g className="i-flame" style={o('50% 100%')}>
          <path d="M12 2.4c3.1 3.2 4 5.2 4 7.1a4 4 0 0 1-8 0c0-1.9.9-3.9 4-7.1Z" fill={p.f} />
          <g className="i-core" style={o('50% 100%')}>
            <path d="M12 7.6c1.4 1.6 1.7 2.5 1.7 3.3a1.7 1.7 0 0 1-3.4 0c0-.8.3-1.7 1.7-3.3Z" fill="#FFF3C4" />
          </g>
          <Hl d="M10.2 6.8c.4-1 .9-1.7 1.5-2.4" width={0.9} opacity={0.8} />
        </g>
        <g className="i-spark-l" opacity={0} style={o('50% 50%')}>
          <path d={starPath(6.4, 7.6, 1.3, 0.4, 4)} fill={p.g} />
        </g>
        <g className="i-spark-r" opacity={0} style={o('50% 50%')}>
          <path d={starPath(17.6, 7.6, 1.3, 0.4, 4)} fill={p.p} />
        </g>
      </>
    )}
  </IconBase>
);

const XP_STAR = 'M12 3 13.8 10.2 21 12 13.8 13.8 12 21 10.2 13.8 3 12 10.2 10.2Z';

/** Опыт: золотая четырёхлучевая искра, сложенная из бумаги (тёмные половины лучей — сгибы). */
export const IconXp = (props: IconProps) => (
  <IconBase name="xp" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={6} ry={1.2} />
        <g className="i-star" style={o('50% 50%')}>
          <path d={XP_STAR} fill={SIDE.g} stroke={SIDE.g} strokeWidth=".8" transform="translate(0 .8)" />
          <path d={XP_STAR} fill={p.g} stroke={p.g} strokeWidth=".8" />
          <path
            d="M12 3 13.8 10.2 12 12ZM21 12 13.8 13.8 12 12ZM12 21 10.2 13.8 12 12ZM3 12 10.2 10.2 12 12Z"
            fill={SIDE.g}
            fillOpacity=".5"
          />
          <Hl d="m11.4 6.2-.5 3.2" width={0.9} />
        </g>
        <g className="i-glow" opacity={0} style={o('12px 12px', 'view-box')}>
          <path
            d="m5.5 5.5 1.3 1.3M18.5 5.5l-1.3 1.3M5.5 18.5l1.3-1.3M18.5 18.5l-1.3-1.3"
            stroke={GOLD}
            strokeWidth="1.6"
          />
        </g>
      </>
    )}
  </IconBase>
);

export type LevelIconProps = IconProps & { value?: number | string };
const SHIELD = 'M12 3l7 2.5v6c0 4.5-3 8-7 9.5-4-1.5-7-5-7-9.5v-6Z';

/** Уровень: фиолетовый щит-переплёт с корешком слева и белым номером. */
export const IconLevel = ({ value, ...props }: LevelIconProps) => (
  <IconBase name="level" {...props}>
    {(p) => (
      <>
        <Shadow p={p} rx={6.5} ry={1.3} />
        <g className="i-shield" style={o('50% 100%')}>
          <Solid d={SHIELD} fill={p.v} side={SIDE.v} />
          <path d="M5 5.5 8 4.43v14.04C6.3 17 5 14.5 5 11.5Z" fill={p.d} fillOpacity=".55" />
          <Hl d="M9.4 5.3 12 4.4" />
        </g>
        <g className="i-value" style={o('50% 50%')}>
          {value === undefined ? (
            <path d="m10.8 13.6 2.7-2.7 2.7 2.7" stroke={WHITE} strokeWidth="2" />
          ) : (
            <>
              <text
                x="13.6"
                y="15.6"
                textAnchor="middle"
                fontSize="8"
                fontWeight="800"
                fontFamily="inherit"
                fill={SIDE.v}
              >
                {value}
              </text>
              <text x="13.6" y="15" textAnchor="middle" fontSize="8" fontWeight="800" fontFamily="inherit" fill={WHITE}>
                {value}
              </text>
            </>
          )}
        </g>
      </>
    )}
  </IconBase>
);

const NEW_AUTHOR_LEAF = 'M21 7c-3.5 1-5 4-4.5 9.5 3-1 4.5-4 4.5-9.5Z';
const NEW_AUTHOR_BODY = 'M2.8 21.2a6.2 6.2 0 0 1 12.4 0Z';

/** Новый автор: фиолетовый силуэт, рядом розовое перо выводит строку. */
export const IconNewAuthor = (props: IconProps) => (
  <IconBase name="new-author" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cx={11} rx={9} />
        <g className="i-person" style={o('50% 100%')}>
          <circle cx="9" cy="8.9" r="3.6" fill={SIDE.v} />
          <circle cx="9" cy="8" r="3.6" fill={p.v} />
          <path d={NEW_AUTHOR_BODY} fill={SIDE.v} transform="translate(0 .4)" />
          <path d={NEW_AUTHOR_BODY} fill={p.v} />
          <Hl d="M6.7 6.6a2.4 2.4 0 0 1 1.4-1.5" />
          <Hl d="M4.6 18.3a4.4 4.4 0 0 1 2-2" />
        </g>
        <path className="i-ink" pathLength={1} d="M16 21.2h4.6" stroke={VIOLET} strokeWidth="1.6" />
        <g className="i-quill" style={o('0% 100%')}>
          <path d={NEW_AUTHOR_LEAF} fill={p.p} />
          <path d="M20.4 8.2 17.4 15.6" stroke={WHITE} strokeOpacity=".7" strokeWidth=".8" />
          <path d="m16.5 16.5-1 2.6" stroke={SIDE.v} strokeWidth="1.3" />
        </g>
      </>
    )}
  </IconBase>
);

const STAR = 'm12 3 2.8 5.7 6.2.9-4.5 4.4 1.1 6.2-5.6-3-5.6 3 1.1-6.2L3 9.6l6.2-.9L12 3Z';

export type StarIconProps = IconProps & { filled?: boolean };

/** Оценка: пустая звезда — светлая глина, заполненная — золото, налитое снизу, как чернила. */
export const IconStar = ({ filled = false, className, ...props }: StarIconProps) => (
  <IconBase name="star" className={cx(filled && 'is-filled', className)} {...props}>
    {(p) => (
      <>
        <Shadow p={p} cy={22} rx={6.5} ry={1.2} />
        <g className="i-star" style={o('50% 50%')}>
          <path
            d={STAR}
            fill={filled ? SIDE.g : SIDE.w}
            stroke={filled ? SIDE.g : SIDE.w}
            strokeWidth="1.2"
            transform="translate(0 .8)"
          />
          <path d={STAR} fill={p.w} stroke={p.w} strokeWidth="1.2" />
          {filled && (
            <g className="i-ink" style={o('50% 100%')}>
              <path d={STAR} fill={p.g} stroke={p.g} strokeWidth="1.2" />
            </g>
          )}
          <Hl d="M10.2 8.9 11.5 6.2" width={1.1} />
        </g>
      </>
    )}
  </IconBase>
);

const TOP_SHEET = 'M11 3h5.2l4.3 4.3v6.3a1.4 1.4 0 0 1-1.4 1.4H11a1.4 1.4 0 0 1-1.4-1.4V4.4A1.4 1.4 0 0 1 11 3Z';

/** Страницы: стопка из трёх листов, верхний — с загнутым уголком и строкой. */
export const IconPages = (props: IconProps) => (
  <IconBase name="pages" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cx={11} rx={8} />
        <g className="i-sheet-3" style={o('0% 100%')}>
          <rect x="3.5" y="9" width="10.5" height="12" rx="1.4" fill="#D3C7FF" />
        </g>
        <g className="i-sheet-2" style={o('0% 100%')}>
          <rect x="6.5" y="6" width="10.5" height="12" rx="1.4" fill="#E9E2FF" />
        </g>
        <g className="i-page" style={o('0% 100%')}>
          <path d={TOP_SHEET} fill={SIDE.w} transform="translate(0 .7)" />
          <path d={TOP_SHEET} fill={p.w} />
          <g className="i-corner" style={o('0% 100%')}>
            <path d="M16.2 3v3a1.3 1.3 0 0 0 1.3 1.3h3Z" fill={p.v} />
          </g>
          <path className="i-text" pathLength={1} d="M12.3 10.4h5" stroke={VIOLET} strokeWidth="1.5" />
          <path className="i-detail" d="M12.3 12.6h3.2" stroke={SIDE.w} strokeWidth="1.2" />
        </g>
      </>
    )}
  </IconBase>
);

const TAG = 'M12 3H5a2 2 0 0 0-2 2v7l9 9 9-9Z';

/** Жанр: мятный ярлычок с отверстием и двумя белыми строками. */
export const IconGenre = (props: IconProps) => (
  <IconBase name="genre" {...props}>
    {(p) => (
      <>
        <Shadow p={p} cx={12.5} rx={6.5} ry={1.2} />
        <g className="i-tag" style={o('25% 25%')}>
          <path d={TAG} fill={SIDE.m} stroke={SIDE.m} strokeWidth="1.2" transform="translate(0 .9)" />
          <path d={TAG} fill={p.m} stroke={p.m} strokeWidth="1.2" />
          <circle cx="7.5" cy="7.5" r="1.5" fill={SIDE.m} />
          <circle cx="7.5" cy="7.9" r="1.1" fill={WHITE} fillOpacity=".9" />
          <path className="i-line" pathLength={1} d="m9.6 14.4 4.4-4.4" stroke={WHITE} strokeWidth="1.5" />
          <path className="i-line-2" pathLength={1} d="m12.6 16.4 2.9-2.9" stroke={WHITE} strokeWidth="1.5" />
          <Hl d="M4.4 9.8V5.4a1 1 0 0 1 1-1h3.2" />
        </g>
      </>
    )}
  </IconBase>
);

/* ───────────────────────────── Достижения ───────────────────────────── */

type Coin = 'gold' | 'violet';
type MedalBaseProps = MedalProps & { name: string; coin?: Coin; children: (paint: Paint) => ReactNode };

/**
 * Общий медальон: монета r=9 с толщиной и внутренним ободком, эмблема внутри круга r≈7,
 * блик по ободку, замочек справа внизу (виден только с классом `is-locked`).
 */
function Medal({ name, coin = 'gold', locked = false, className, children, ...props }: MedalBaseProps) {
  return (
    <IconBase name={name} className={cx('qi-medal', locked && 'is-locked', className)} {...props}>
      {(p) => (
        <>
          <Shadow p={p} cy={22.4} rx={8} ry={1.3} />
          <g className="i-coin" style={o('50% 50%')}>
            <circle cx="12" cy="12.9" r="9" fill={coin === 'gold' ? SIDE.g : SIDE.v} />
            <circle cx="12" cy="12" r="9" fill={coin === 'gold' ? p.c : p.v} />
            <circle
              cx="12"
              cy="12"
              r="7.6"
              stroke={coin === 'gold' ? '#E3921C' : '#D6CBFF'}
              strokeOpacity=".55"
              strokeWidth=".8"
            />
            <Hl d="M5.4 8.4a7.4 7.4 0 0 1 3.4-3.5" width={1.1} opacity={0.85} />
            <circle
              className="i-glint"
              cx="12"
              cy="12"
              r="8.3"
              pathLength={1}
              strokeDasharray="0.1 0.9"
              strokeDashoffset={0.45}
              stroke={WHITE}
              strokeWidth={1.3}
              opacity={0}
            />
          </g>
          <g className="i-emblem" style={o('50% 50%')}>
            {children(p)}
          </g>
          <g className="i-lock" opacity={0} style={o('50% 100%')}>
            <g className="i-shackle" style={o('100% 100%')}>
              <path d="M15.9 16.2v-1.6a1.6 1.6 0 0 1 3.2 0v1.6" stroke="#8C84A6" strokeWidth="1.5" />
            </g>
            <rect x="14.4" y="16.9" width="6.2" height="4.8" rx="1.3" fill={SIDE.n} />
            <rect x="14.4" y="16.1" width="6.2" height="4.8" rx="1.3" fill={p.n} />
            <circle cx="17.5" cy="18.3" r=".7" fill="#6B6385" />
          </g>
        </>
      )}
    </IconBase>
  );
}

const SPREAD = 'M12 10.5c-1.5-1-3.4-1.3-5.5-.9V16c2.1-.4 4-.1 5.5.9 1.5-1 3.4-1.3 5.5-.9V9.6c-2.1-.4-4-.1-5.5.9Z';

/** Первая страница: раскрытая книга, правая страница перелистывается. */
export const MedalFirstPage = (props: MedalProps) => (
  <Medal name="medal-first-page" {...props}>
    {(p) => (
      <>
        <g className="i-book">
          <path d={SPREAD} fill={p.v} transform="translate(0 .9)" />
          <path d={SPREAD} fill={p.w} />
          <path d="M12 10.5v6.4" stroke={SIDE.w} strokeWidth=".8" />
          <path className="i-detail" d="M8.2 12.2h2.2M8.2 14h2.2" stroke={SIDE.w} strokeWidth=".9" />
        </g>
        <g className="i-page" style={o('0% 100%')}>
          <path d="M12 10.5c.6-2.1 2-3.5 4-3.9-.1 1.4.4 2.4 1.5 3-1.9-.4-4-.1-5.5.9Z" fill={p.p} />
        </g>
      </>
    )}
  </Medal>
);

const WORM_BOOK = 'M6.8 14.2c1.7-.6 3.5-.5 5.2.4 1.7-.9 3.5-1 5.2-.4v2.4c-1.7-.6-3.5-.5-5.2.4-1.7-.9-3.5-1-5.2-.4Z';

/** Книжный червь: мятный червячок в очках выглядывает из разворота, рядом петлёй выныривает хвостик. */
export const MedalBookworm = (props: MedalProps) => (
  <Medal name="medal-bookworm" {...props}>
    {(p) => (
      <>
        <g className="i-worm" style={o('50% 100%')}>
          <circle cx="11" cy="10.2" r="3.4" fill={SIDE.m} />
          <circle cx="11" cy="9.6" r="3.4" fill={p.m} />
          <g className="i-eyes" style={o('50% 50%')}>
            <circle cx="9.6" cy="9.4" r=".55" fill={INK} />
            <circle cx="12.4" cy="9.4" r=".55" fill={INK} />
          </g>
          <g className="i-glasses" style={o('50% 50%')}>
            <circle cx="9.6" cy="9.4" r="1.35" fill={WHITE} fillOpacity=".35" stroke={INK} strokeWidth=".9" />
            <circle cx="12.4" cy="9.4" r="1.35" fill={WHITE} fillOpacity=".35" stroke={INK} strokeWidth=".9" />
          </g>
          <path className="i-detail" d="M10.2 11.4q.8.5 1.6 0" stroke={INK} strokeWidth=".8" />
          <Hl d="M8.6 7.6a2.6 2.6 0 0 1 1.2-1.1" width={0.9} />
        </g>
        <g className="i-tail" style={o('50% 100%')}>
          <path d="M14.6 14.2c0-1.9 2.4-1.9 2.4 0" stroke={p.m} strokeWidth="1.8" />
        </g>
        <g className="i-book" style={o('50% 100%')}>
          <path d={WORM_BOOK} fill={p.v} transform="translate(0 .9)" />
          <path d={WORM_BOOK} fill={p.w} />
        </g>
      </>
    )}
  </Medal>
);

const FAN = [
  [-28, 'p'],
  [28, 'm'],
  [-14, 'g'],
  [14, 'w'],
  [0, 'v'],
] as const;

/** Коллекционер: веер из пяти разноцветных карточек, центральная — со звездой. */
export const MedalCollector = (props: MedalProps) => (
  <Medal name="medal-collector" {...props}>
    {(p) => (
      <>
        {FAN.map(([angle, material]) => {
          const style: CSSProperties & Record<'--fan', string> = {
            ...o('12px 19px', 'view-box'),
            '--fan': `${angle}deg`,
          };
          return (
            <g key={angle} className={cx('i-card', angle === 0 && 'i-card-front')} style={style}>
              <rect
                x="9.9"
                y="8.3"
                width="4.2"
                height="6.7"
                rx="1"
                transform={`rotate(${angle} 12 19)`}
                fill={p[material]}
                stroke={WHITE}
                strokeWidth=".7"
              />
              {angle === 0 && <path d={starPath(12, 11.8, 1.5, 0.65)} fill={WHITE} />}
            </g>
          );
        })}
      </>
    )}
  </Medal>
);

const LOYAL_BOOKS = [8.45, 12, 15.55] as const;

/** Верный читатель: три фиолетовые книги одного автора с одинаковыми розовыми ляссе. */
export const MedalLoyal = (props: MedalProps) => (
  <Medal name="medal-loyal" {...props}>
    {(p) => (
      <>
        <g className="i-books" style={o('50% 100%')}>
          {LOYAL_BOOKS.map((x) => (
            <g key={x}>
              <rect x={x - 1.45} y="8.3" width="2.9" height="7.4" rx=".8" fill={SIDE.v} />
              <rect x={x - 1.45} y="7.5" width="2.9" height="7.4" rx=".8" fill={p.v} />
              <rect x={x - 1.45} y="9.2" width="2.9" height=".9" fill={p.g} />
            </g>
          ))}
        </g>
        {LOYAL_BOOKS.map((x, index) => (
          <g key={x} className={`i-ribbon i-ribbon-${index + 1}`} style={o('50% 0%')}>
            <path d={`M${x - 0.75} 15.5v2.4l.75-.6.75.6v-2.4Z`} fill={p.p} />
          </g>
        ))}
      </>
    )}
  </Medal>
);

const WING_L = 'M9.6 10.4C8 8.9 6.7 8.7 5.4 9.4c.8.7 1.1 1.4 1.2 2.1-.6.3-.8.8-.7 1.5 1.3.3 2.6 0 3.7-.5Z';
const WING_R = 'M14.4 10.4c1.6-1.5 2.9-1.7 4.2-1-.8.7-1.1 1.4-1.2 2.1.6.3.8.8.7 1.5-1.3.3-2.6 0-3.7-.5Z';

/** Марафонец: фиолетовая книга с белыми крыльями. */
export const MedalMarathon = (props: MedalProps) => (
  <Medal name="medal-marathon" {...props}>
    {(p) => (
      <>
        <g className="i-wing-l" style={o('100% 50%')}>
          <path d={WING_L} fill={p.w} stroke={SIDE.w} strokeWidth=".6" />
        </g>
        <g className="i-wing-r" style={o('0% 50%')}>
          <path d={WING_R} fill={p.w} stroke={SIDE.w} strokeWidth=".6" />
        </g>
        <g className="i-book" style={o('50% 50%')}>
          <rect x="9.4" y="8.2" width="5.2" height="9" rx="1" fill={SIDE.v} />
          <rect x="9.4" y="7.4" width="5.2" height="9" rx="1" fill={p.v} />
          <rect x="9.4" y="7.4" width="1.4" height="9" rx=".7" fill={p.d} fillOpacity=".6" />
          <path className="i-detail" d="M12 10h1.6M12 11.8h1.2" stroke={WHITE} strokeOpacity=".8" strokeWidth=".9" />
        </g>
      </>
    )}
  </Medal>
);

/** Всеядный: четыре разных корешка — тонкий, толстый, с круглым верхом, с ляссе. */
export const MedalOmnivore = (props: MedalProps) => (
  <Medal name="medal-omnivore" {...props}>
    {(p) => (
      <>
        <g className="i-spine i-spine-1" style={o('50% 100%')}>
          <rect x="6.5" y="9" width="2.5" height="7" rx=".6" fill={p.p} />
          <path className="i-detail" d="M6.5 11h2.5" stroke={WHITE} strokeOpacity=".7" strokeWidth=".8" />
        </g>
        <g className="i-spine i-spine-2" style={o('50% 100%')}>
          <rect x="9" y="11.5" width="3" height="4.5" rx=".6" fill={p.g} />
          <path className="i-detail" d="M9 13.7h3" stroke={WHITE} strokeOpacity=".8" strokeWidth=".8" />
        </g>
        <g className="i-spine i-spine-3" style={o('50% 100%')}>
          <path d="M12 16V9a1.25 1.25 0 0 1 2.5 0v7Z" fill={p.m} />
        </g>
        <g className="i-spine i-spine-4" style={o('50% 100%')}>
          <path className="i-detail" d="M15.4 10.2V8l.6.5.6-.5v2.2Z" fill={p.p} />
          <rect x="14.5" y="10" width="3" height="6" rx=".6" fill={p.v} />
        </g>
        <rect x="6.2" y="16" width="11.6" height="1.4" rx=".7" fill={p.d} />
      </>
    )}
  </Medal>
);

/** Тяжеловес: толстый фиолетовый том с обрезом страниц, на нём тёмная гиря. */
export const MedalHeavyweight = (props: MedalProps) => (
  <Medal name="medal-heavyweight" {...props}>
    {(p) => (
      <>
        <g className="i-tome" style={o('50% 100%')}>
          <rect x="6.8" y="12.6" width="10.4" height="5" rx="1" fill={SIDE.v} />
          <rect x="6.8" y="11.7" width="10.4" height="5" rx="1" fill={p.v} />
          <rect x="8.8" y="12.6" width="8" height="3.2" rx=".5" fill={p.w} />
          <path className="i-detail" d="M9.6 13.6h6.6M9.6 14.8h6.6" stroke={SIDE.w} strokeWidth=".6" />
        </g>
        <g className="i-weight" style={o('50% 100%')}>
          <path d="M9.5 8.8C8.3 3.8 15.7 3.8 14.5 8.8" stroke={p.d} strokeWidth="1.6" />
          <path d="M9.4 11.7a3 3 0 1 1 5.2 0Z" fill={p.d} />
          <Hl d="M9.9 9.6a1.9 1.9 0 0 1 1.1-1.1" width={0.9} opacity={0.6} />
        </g>
      </>
    )}
  </Medal>
);

const STREAK_DAYS = [
  [10, 12.6],
  [14, 12.6],
  [10, 14.8],
  [14, 14.8],
] as const;

/** Без пропусков: ежедневник на кольцах, четыре отмеченные недели. */
export const MedalStreak = (props: MedalProps) => (
  <Medal name="medal-streak" {...props}>
    {(p) => (
      <>
        <g className="i-calendar" style={o('50% 50%')}>
          <rect x="7" y="8.3" width="10" height="9" rx="1.3" fill={SIDE.w} />
          <rect x="7" y="7.5" width="10" height="9" rx="1.3" fill={p.w} />
          <path d="M7 10.6V8.8a1.3 1.3 0 0 1 1.3-1.3h7.4A1.3 1.3 0 0 1 17 8.8v1.8Z" fill={p.p} />
          <path d="M9.5 6.2v2.4M14.5 6.2v2.4" stroke={p.d} strokeWidth="1.3" />
          <path className="i-detail" d="M15 16.5v1.8l.6-.5.6.5v-1.8Z" fill={p.v} />
        </g>
        {STREAK_DAYS.map(([x, y], index) => (
          <g key={`${x}-${y}`} className={`i-day i-day-${index + 1}`} style={o('50% 50%')}>
            <circle cx={x} cy={y} r="1" fill={p.m} />
          </g>
        ))}
      </>
    )}
  </Medal>
);

const LEGEND_RAYS = ['M6.8 9.2 5.9 8.7', 'M6.5 12h-1', 'm17.2 9.2.9-.5', 'M17.5 12h1'] as const;
const CROWN = 'M8.5 10.5V6.8l1.8 1.5L12 6l1.7 2.3 1.8-1.5v3.7Z';

/** Легенда полки: на фиолетовой монете розовая книга в золотой короне, по бокам лучи. */
export const MedalLegend = (props: MedalProps) => (
  <Medal name="medal-legend" coin="violet" {...props}>
    {(p) => (
      <>
        <g className="i-book" style={o('50% 100%')}>
          <rect x="8.5" y="11.3" width="7" height="7" rx="1" fill={SIDE.p} />
          <rect x="8.5" y="10.5" width="7" height="7" rx="1" fill={p.p} />
          <rect x="8.5" y="10.5" width="1.6" height="7" rx=".8" fill={SIDE.p} fillOpacity=".6" />
          <path className="i-detail" d="M11.8 13h2M11.8 14.8h1.4" stroke={WHITE} strokeOpacity=".85" strokeWidth=".9" />
        </g>
        <g className="i-crown" style={o('50% 100%')}>
          <path d={CROWN} fill={SIDE.g} stroke={SIDE.g} strokeWidth=".6" transform="translate(0 .6)" />
          <path d={CROWN} fill={p.g} stroke={p.g} strokeWidth=".6" />
        </g>
        {LEGEND_RAYS.map((d, index) => (
          <g key={d} className={`i-ray i-ray-${index + 1}`} style={o('50% 50%')}>
            <path d={d} stroke={GOLD} strokeWidth="1.4" />
          </g>
        ))}
      </>
    )}
  </Medal>
);

/* ───────────────────────────── Редкость ───────────────────────────── */

const GEM_BOOKMARK = 'M8.5 6.5h7l3.5 4v10L12 17l-7 3.5v-10Z';
const TONE_MATERIAL = { common: 'n', rare: 'm', epic: 'v', legendary: 'g' } as const;

export type RarityBadgeProps = IconProps & { tone?: RarityTone };

/**
 * Бейдж редкости: закладка с огранённым верхом.
 * common — серая гладкая; rare — мятная с поясом грани; epic — фиолетовая с гранями и искрой;
 * legendary — золотая с короной и лучами.
 */
export const RarityBadge = ({ tone = 'common', className, ...props }: RarityBadgeProps) => {
  const rank = ['common', 'rare', 'epic', 'legendary'].indexOf(tone);
  const material = TONE_MATERIAL[tone];
  return (
    <IconBase name="rarity" className={cx(`tone-${tone}`, className)} {...props}>
      {(p) => (
        <>
          <Shadow p={p} rx={6.5} ry={1.2} />
          <g className="i-gem" style={o('50% 50%')}>
            <path
              d={GEM_BOOKMARK}
              fill={SIDE[material]}
              stroke={SIDE[material]}
              strokeWidth="1.2"
              transform="translate(0 .9)"
            />
            <path d={GEM_BOOKMARK} fill={p[material]} stroke={p[material]} strokeWidth="1.2" />
            <path d="M8.5 6.5h7l3.5 4H5Z" fill={WHITE} fillOpacity=".28" />
            {rank >= 1 && (
              <path
                className="i-facet"
                pathLength={1}
                d="M5 10.5h14"
                stroke={WHITE}
                strokeOpacity=".7"
                strokeWidth=".9"
              />
            )}
            {rank === 1 && (
              <path className="i-detail" d="m7.5 14.5 2-2" stroke={WHITE} strokeOpacity=".7" strokeWidth=".9" />
            )}
            {rank >= 2 && (
              <path
                className="i-facet-crown"
                pathLength={1}
                d="m8.5 6.5 1.8 4M15.5 6.5l-1.8 4"
                stroke={WHITE}
                strokeOpacity=".6"
                strokeWidth=".8"
              />
            )}
            <Hl d="M6.4 12v5" opacity={0.55} />
          </g>
          {rank >= 2 && (
            <g className="i-spark" style={o('50% 50%')}>
              <path d={starPath(12, 13.6, 2.2, 0.6, 4)} fill={WHITE} />
              <path
                className="i-detail"
                d={`${starPath(16.3, 15.6, 0.8, 0.25, 4)}${starPath(7.7, 15.6, 0.8, 0.25, 4)}`}
                fill={WHITE}
                fillOpacity=".8"
              />
            </g>
          )}
          {rank >= 3 && (
            <>
              <g className="i-crown" style={o('50% 100%')}>
                <path d="M8.5 6.5v-3l1.8 1.5L12 3l1.7 2 1.8-1.5v3Z" fill={p.p} stroke={p.p} strokeWidth=".6" />
              </g>
              <g className="i-ray i-ray-1" style={o('50% 50%')}>
                <path d="m5.2 4.3 1.2 1.2" stroke={GOLD} strokeWidth="1.4" />
              </g>
              <g className="i-ray i-ray-2" style={o('50% 50%')}>
                <path d="m18.8 4.3-1.2 1.2" stroke={GOLD} strokeWidth="1.4" />
              </g>
              <g className="i-ray i-ray-3 i-detail" style={o('50% 50%')}>
                <path d="M3.4 8h1.4M20.6 8h-1.4" stroke={GOLD} strokeWidth="1.1" />
              </g>
            </>
          )}
        </>
      )}
    </IconBase>
  );
};
