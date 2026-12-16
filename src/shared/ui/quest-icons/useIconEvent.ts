import { useCallback, useEffect, useRef } from 'react';

/**
 * Запускает праздничное состояние иконки (`is-event`) из кода:
 *
 *   const addIcon = useIconEvent();
 *   <IconPlus ref={addIcon.ref} />
 *   await addBook(); addIcon.play();
 *
 * Класс снимается и ставится заново с принудительным reflow, поэтому событие
 * перезапускается даже посреди предыдущего. После `duration` класс убирается,
 * чтобы иконка вернулась к idle/hover.
 */
export function useIconEvent<T extends SVGSVGElement = SVGSVGElement>(duration = 1300) {
  const ref = useRef<T>(null);
  const timer = useRef<number | undefined>(undefined);

  useEffect(() => () => window.clearTimeout(timer.current), []);

  const play = useCallback(() => {
    const icon = ref.current;
    if (!icon) return;
    icon.classList.remove('is-event');
    void icon.getBoundingClientRect();
    icon.classList.add('is-event');
    window.clearTimeout(timer.current);
    timer.current = window.setTimeout(() => icon.classList.remove('is-event'), duration);
  }, [duration]);

  return { ref, play };
}
