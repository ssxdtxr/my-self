import type { CSSProperties } from 'react';
import './skeleton.css';

/** A grey shimmering block standing in for content that is loading. Decorative. */
export function Skeleton({ className = '', style }: { className?: string; style?: CSSProperties }) {
  return <i aria-hidden="true" className={`skel ${className}`} style={style} />;
}

/** Three hopping books: an inline "busy" mark next to loading text. */
export function BookDots() {
  return (
    <span className="book-dots" aria-hidden="true">
      <i />
      <i />
      <i />
    </span>
  );
}
