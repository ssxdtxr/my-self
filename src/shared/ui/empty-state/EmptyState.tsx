import type { ReactNode } from 'react';
import './empty-state.css';

export type EmptyArt = 'start' | 'shelf' | 'search' | 'cards' | 'medal' | 'candle' | 'done' | 'broken' | 'storage';

interface Props {
  art: EmptyArt;
  title: string;
  children: ReactNode;
  /** Buttons; the first one is the main action. */
  actions?: ReactNode;
  /** Small print under the actions: a tip or what happens next. */
  hint?: ReactNode;
  compact?: boolean;
  /** 3 when the state sits inside a section that already has an h2. */
  headingLevel?: 2 | 3;
}

/**
 * One pattern for every "nothing to show" moment: a living illustration, what is missing and why,
 * the one action that fixes it, and a tip about what comes next.
 */
export function EmptyState({ art, title, children, actions, hint, compact = false, headingLevel = 2 }: Props) {
  const Heading = headingLevel === 3 ? 'h3' : 'h2';
  return (
    <section className={`glass empty-state rounded-[26px] ${compact ? 'compact' : ''}`} aria-label={title}>
      <EmptyArtwork art={art} />
      <div className="empty-body">
        <Heading className="empty-title">{title}</Heading>
        <div className="empty-text text-muted">{children}</div>
        {actions && <div className="empty-actions">{actions}</div>}
        {hint && <p className="empty-hint">{hint}</p>}
      </div>
    </section>
  );
}

const ink = '#1B1433';

export function EmptyArtwork({ art }: { art: EmptyArt }) {
  return (
    <svg
      className={`empty-art art-${art}`}
      viewBox="0 0 160 110"
      aria-hidden="true"
      fill="none"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <ellipse className="ea-shadow" cx="80" cy="100" rx="46" ry="6" fill="rgba(124,92,255,.12)" />
      {ART[art]}
    </svg>
  );
}

const ART: Record<EmptyArt, ReactNode> = {
  // A closed book with a torn page sticking out; letters have fallen out and keep trying to climb back.
  broken: (
    <>
      <g className="ea-float">
        <rect x="48" y="16" width="64" height="76" rx="8" fill="#F4F0FF" stroke={ink} strokeWidth="2.5" />
        <path d="M58 16v76" stroke={ink} strokeWidth="2.5" />
        <g className="ea-tear" style={{ transformBox: 'fill-box', transformOrigin: '0% 100%' }}>
          <path d="M100 30h24l-5 8 6 7-7 6 5 9h-23z" fill="#fff" stroke={ink} strokeWidth="2.5" />
          <path d="M104 40h10M104 48h8" stroke="rgba(124,92,255,.35)" strokeWidth="2.5" />
        </g>
        <path className="ea-crack" d="M80 26l-6 14 9 6-8 14 7 8-5 14" stroke="#F2577F" strokeWidth="3" pathLength={1} />
      </g>
      <text
        className="ea-letter l1"
        x="30"
        y="92"
        fontFamily="Unbounded, sans-serif"
        fontWeight="700"
        fontSize="14"
        fill="#7C5CFF"
      >
        А
      </text>
      <text
        className="ea-letter l2"
        x="122"
        y="96"
        fontFamily="Unbounded, sans-serif"
        fontWeight="700"
        fontSize="12"
        fill="#FF6B8B"
      >
        Я
      </text>
      <text
        className="ea-letter l3"
        x="40"
        y="70"
        fontFamily="Unbounded, sans-serif"
        fontWeight="700"
        fontSize="10"
        fill="#FFC861"
      >
        Ж
      </text>
    </>
  ),
  // A card-catalog drawer that will not open: it tugs, the lock holds, a little cross blinks.
  storage: (
    <>
      <rect x="36" y="26" width="88" height="66" rx="10" fill="#fff" stroke={ink} strokeWidth="2.5" />
      <path d="M36 59h88" stroke={ink} strokeWidth="2.5" />
      <g className="ea-tug">
        <rect x="44" y="34" width="72" height="18" rx="5" fill="#EDE8FF" stroke={ink} strokeWidth="2.5" />
        <path d="M72 43h16" stroke={ink} strokeWidth="3" />
      </g>
      <rect x="44" y="66" width="72" height="18" rx="5" fill="#F4F0FF" stroke={ink} strokeWidth="2.5" />
      <path d="M72 75h16" stroke={ink} strokeWidth="3" />
      <g className="ea-lock" style={{ transformBox: 'fill-box', transformOrigin: '50% 100%' }}>
        <path d="M118 22v-5a7 7 0 0 1 14 0v5" stroke={ink} strokeWidth="2.5" />
        <rect x="114" y="22" width="22" height="17" rx="4" fill="#FFC861" stroke={ink} strokeWidth="2.5" />
      </g>
      <g className="ea-blink">
        <circle cx="30" cy="28" r="10" fill="#FFE3EA" />
        <path d="M26 24l8 8M34 24l-8 8" stroke="#F2577F" strokeWidth="2.5" />
      </g>
    </>
  ),
  // An open book with a blank page turning and a star waiting to be earned.
  start: (
    <>
      <g className="ea-float">
        <path d="M30 34c16-6 32-6 50 4v52c-18-10-34-10-50-4z" fill="#fff" stroke={ink} strokeWidth="2.5" />
        <path d="M130 34c-16-6-32-6-50 4v52c18-10 34-10 50-4z" fill="#F4F0FF" stroke={ink} strokeWidth="2.5" />
        <g className="ea-leaf" style={{ transformBox: 'fill-box', transformOrigin: '0% 50%' }}>
          <path d="M80 38c14-8 28-9 40-6v48c-12-3-26-2-40 6z" fill="#fff" stroke={ink} strokeWidth="2.5" />
        </g>
        <path
          d="M40 48h28M40 58h22M92 48h26"
          stroke="rgba(124,92,255,.35)"
          strokeWidth="2.5"
          pathLength={1}
          className="ea-lines"
        />
      </g>
      <path
        className="ea-spark"
        d="M80 6l3.5 7.5 8 1-6 5.5 1.6 8L80 24l-7.1 4 1.6-8-6-5.5 8-1z"
        fill="#FFC861"
        stroke="#E59A1C"
        strokeWidth="1.5"
      />
      <circle className="ea-dot d1" cx="44" cy="20" r="3" fill="#FF6B8B" />
      <circle className="ea-dot d2" cx="118" cy="16" r="2.5" fill="#7C5CFF" />
    </>
  ),
  // An empty shelf: a lone bookmark swings, dust drifts in the light.
  shelf: (
    <>
      <path d="M18 78h124" stroke={ink} strokeWidth="3" />
      <path d="M26 78v12M134 78v12" stroke={ink} strokeWidth="3" />
      <g className="ea-lean" style={{ transformBox: 'fill-box', transformOrigin: '0% 100%' }}>
        <rect x="108" y="36" width="14" height="42" rx="3" fill="#B9A6FF" stroke={ink} strokeWidth="2.5" />
        <path d="M112 44h6" stroke="#fff" strokeWidth="2" />
      </g>
      <g className="ea-swing" style={{ transformBox: 'fill-box', transformOrigin: '50% 0%' }}>
        <path d="M60 14v40l6-6 6 6V14" fill="#FF6B8B" stroke={ink} strokeWidth="2.5" />
      </g>
      <path d="M60 14h12" stroke={ink} strokeWidth="2.5" />
      <path
        className="ea-outline"
        d="M34 76V44a3 3 0 0 1 3-3h10a3 3 0 0 1 3 3v32M84 76V38a3 3 0 0 1 3-3h10a3 3 0 0 1 3 3v38"
        stroke="rgba(27,20,51,.25)"
        strokeWidth="2"
        strokeDasharray="4 5"
      />
      <circle className="ea-dust a" cx="40" cy="30" r="1.8" fill="#FFC861" />
      <circle className="ea-dust b" cx="96" cy="24" r="1.4" fill="#7C5CFF" />
      <circle className="ea-dust c" cx="128" cy="20" r="1.6" fill="#FF6B8B" />
    </>
  ),
  // A magnifier sweeps over blank lines and finds only a question mark.
  search: (
    <>
      <rect x="28" y="20" width="104" height="70" rx="12" fill="#fff" stroke={ink} strokeWidth="2.5" />
      <path d="M42 38h56M42 50h40M42 62h50M42 74h30" stroke="rgba(27,20,51,.12)" strokeWidth="5" />
      <g className="ea-sweep">
        <circle cx="96" cy="52" r="17" fill="rgba(124,92,255,.1)" stroke={ink} strokeWidth="3" />
        <path d="M108 64l14 14" stroke={ink} strokeWidth="4" />
        <path
          className="ea-q"
          d="M91 47a5 5 0 1 1 7 4.6c-1.6.8-2 1.6-2 3.4M96 60v.5"
          stroke="#7C5CFF"
          strokeWidth="3"
        />
      </g>
    </>
  ),
  // Three ghost trading cards fan out; the middle one waits for a portrait.
  cards: (
    <>
      <g className="ea-fan l" style={{ transformBox: 'fill-box', transformOrigin: '50% 100%' }}>
        <rect
          x="34"
          y="24"
          width="40"
          height="58"
          rx="8"
          fill="#fff"
          stroke="rgba(27,20,51,.3)"
          strokeWidth="2"
          strokeDasharray="5 5"
        />
      </g>
      <g className="ea-fan r" style={{ transformBox: 'fill-box', transformOrigin: '50% 100%' }}>
        <rect
          x="86"
          y="24"
          width="40"
          height="58"
          rx="8"
          fill="#fff"
          stroke="rgba(27,20,51,.3)"
          strokeWidth="2"
          strokeDasharray="5 5"
        />
      </g>
      <g className="ea-float">
        <rect x="58" y="16" width="44" height="66" rx="9" fill="#fff" stroke={ink} strokeWidth="2.5" />
        <circle cx="80" cy="40" r="10" fill="#EDE8FF" stroke={ink} strokeWidth="2.5" />
        <path d="M68 66c2.5-6 6.5-9 12-9s9.5 3 12 9" stroke={ink} strokeWidth="2.5" />
        <path
          className="ea-q"
          d="M77 37.5a3 3 0 1 1 4.5 2.6c-1 .5-1.5 1-1.5 2.2M80 45v.4"
          stroke="#7C5CFF"
          strokeWidth="2.2"
        />
      </g>
      <path
        className="ea-spark"
        d="M118 12l2 4.5 4.8.6-3.6 3.3 1 4.8-4.2-2.4-4.2 2.4 1-4.8-3.6-3.3 4.8-.6z"
        fill="#FFC861"
      />
    </>
  ),
  // A locked medal on its ribbon; a glint keeps checking the lock.
  medal: (
    <>
      <path d="M66 14l-8 30h12l10-30zM94 14l8 30H90L80 14z" fill="#FFB3C2" stroke={ink} strokeWidth="2.5" />
      <g className="ea-swing" style={{ transformBox: 'fill-box', transformOrigin: '50% 0%' }}>
        <circle cx="80" cy="64" r="24" fill="#E9E5F3" stroke={ink} strokeWidth="2.5" />
        <circle cx="80" cy="64" r="16" fill="none" stroke="rgba(27,20,51,.18)" strokeWidth="2" strokeDasharray="3 4" />
        <g className="ea-lock" style={{ transformBox: 'fill-box', transformOrigin: '50% 100%' }}>
          <path d="M74 62v-4a6 6 0 0 1 12 0v4" stroke={ink} strokeWidth="2.5" />
          <rect x="71" y="62" width="18" height="13" rx="3" fill="#fff" stroke={ink} strokeWidth="2.5" />
        </g>
        <path className="ea-glint" d="M64 50l10 -8" stroke="#fff" strokeWidth="4" />
      </g>
    </>
  ),
  // An unlit candle with a curl of smoke: the streak went out, light it again.
  candle: (
    <>
      <path d="M46 92h68" stroke={ink} strokeWidth="3" />
      <rect x="66" y="46" width="28" height="46" rx="5" fill="#FFF3DC" stroke={ink} strokeWidth="2.5" />
      <path d="M66 56c6 3 10-2 14 1s8 4 14-1" stroke={ink} strokeWidth="2.5" />
      <path d="M80 46v-8" stroke={ink} strokeWidth="2.5" />
      <path
        className="ea-smoke a"
        d="M80 34c-5-5 5-8 0-13s5-8 0-13"
        stroke="rgba(27,20,51,.3)"
        strokeWidth="2.5"
        pathLength={1}
      />
      <path className="ea-smoke b" d="M86 32c-4-4 4-7 0-11" stroke="rgba(27,20,51,.2)" strokeWidth="2" pathLength={1} />
      <path className="ea-ember" d="M80 38c-2.2-2.5-1.5-5 0-7 1.5 2 2.2 4.5 0 7z" fill="#FF9F5A" />
    </>
  ),
  // A trophy that keeps celebrating: every quest of the week is done.
  done: (
    <>
      <g className="ea-float">
        <path d="M58 18h44v20a22 22 0 0 1-44 0z" fill="#FFE3A3" stroke={ink} strokeWidth="2.5" />
        <path d="M58 24H46a10 10 0 0 0 12 14M102 24h12a10 10 0 0 1-12 14" stroke={ink} strokeWidth="2.5" />
        <path d="M80 60v14M66 86h28l-4-12H70z" stroke={ink} strokeWidth="2.5" fill="#fff" />
        <path className="ea-check" d="M70 36l7 7 13-14" stroke="#22B585" strokeWidth="4" pathLength={1} />
      </g>
      <rect className="ea-conf c1" x="34" y="30" width="6" height="9" rx="1.5" fill="#FF6B8B" />
      <rect className="ea-conf c2" x="122" y="26" width="6" height="9" rx="1.5" fill="#7C5CFF" />
      <rect className="ea-conf c3" x="40" y="64" width="5" height="8" rx="1.5" fill="#3BD9A0" />
      <rect className="ea-conf c4" x="118" y="62" width="5" height="8" rx="1.5" fill="#FFC861" />
    </>
  ),
};
