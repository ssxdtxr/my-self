import { useEffect, useRef, useState } from 'react';

/** True when the user asked for less motion, or the environment cannot tell (jsdom, old browsers). */
export function prefersReducedMotion(): boolean {
  if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') return true;
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

/**
 * Rolls a number up to `target` with an ease-out-quart curve: from 0 on mount, from the shown value
 * when the target changes. With reduced motion it returns the target at once.
 */
export function useCountUp(target: number, duration = 1000): number {
  const [value, setValue] = useState(() => (prefersReducedMotion() ? target : 0));
  const shown = useRef(value);

  useEffect(() => {
    const origin = shown.current;
    if (origin === target) return;
    if (prefersReducedMotion()) {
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
  }, [target, duration]);

  // With reduced motion the target is shown straight away, without a render per frame.
  return prefersReducedMotion() ? target : value;
}
