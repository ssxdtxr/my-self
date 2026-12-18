import { useEffect, useRef, useState, useSyncExternalStore } from 'react';

const REDUCE = '(prefers-reduced-motion: reduce)';

/** True when the user asked for less motion, or the environment cannot tell (jsdom, old browsers). */
export function prefersReducedMotion(): boolean {
  if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') return true;
  return window.matchMedia(REDUCE).matches;
}

function subscribe(onChange: () => void): () => void {
  if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') return () => {};
  const query = window.matchMedia(REDUCE);
  query.addEventListener?.('change', onChange);
  return () => query.removeEventListener?.('change', onChange);
}

/** `prefersReducedMotion()` that re-renders when the user changes the setting. */
export function usePrefersReducedMotion(): boolean {
  return useSyncExternalStore(subscribe, prefersReducedMotion, () => true);
}

/**
 * Rolls a number up to `target` with an ease-out-quart curve: from 0 on mount, from the shown value
 * when the target changes. With reduced motion it returns the target at once.
 */
export function useCountUp(target: number, duration = 1000): number {
  const reduced = usePrefersReducedMotion();
  const [value, setValue] = useState(() => (reduced ? target : 0));
  const shown = useRef(value);
  // With reduced motion the number jumps; keep the state in step so switching motion back on later
  // does not bring back an old number.
  if (reduced && value !== target) setValue(target);

  useEffect(() => {
    const origin = shown.current;
    if (origin === target) return;
    if (reduced) {
      shown.current = target;
      return;
    }
    // Time from the first frame: a frame's timestamp can be earlier than performance.now() here.
    let start: number | undefined;
    let frame = 0;
    const tick = (now: number) => {
      start ??= now;
      const k = Math.min(1, (now - start) / duration);
      const next = k === 1 ? target : origin + (target - origin) * (1 - (1 - k) ** 4);
      shown.current = next;
      setValue(next);
      if (k < 1) frame = requestAnimationFrame(tick);
    };
    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [target, duration, reduced]);

  return reduced ? target : value;
}
