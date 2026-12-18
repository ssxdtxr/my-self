import { useCountUp } from '@/shared/lib/motion';

type Props = {
  value: number;
  /** Formats both the rolling and the final number; defaults to a plain integer. */
  format?: (n: number) => string;
  duration?: number;
};

/**
 * A number that counts up to `value`. While it rolls, assistive tech (and tests) read only the
 * final value; the rolling digits are hidden from them.
 */
export function CountUp({ value, format = String, duration = 1000 }: Props) {
  const shown = Math.round(useCountUp(value, duration));
  if (shown === value) return format(value);
  return (
    <>
      <span aria-hidden="true">{format(shown)}</span>
      <span className="sr-only">{format(value)}</span>
    </>
  );
}
