import { type RefObject, useEffect, useRef } from 'react';

export const backgroundSeed = Math.floor(Math.random() * 0x100000000);
const motionStarted = performance.now();
const frameInterval = 1000 / 30;

export function sample(x: number, y: number, seed: number) {
  let hash = Math.imul(x + 971, 1597334677)
    ^ Math.imul(y + 355, 3812015801)
    ^ Math.imul(seed, 1013904223);
  hash = Math.imul(hash ^ (hash >>> 15), 1597334677);
  return ((hash ^ (hash >>> 13)) >>> 0) / 4294967295;
}

export function noise(x: number, y: number, seed: number) {
  const left = Math.floor(x);
  const top = Math.floor(y);
  const dx = x - left;
  const dy = y - top;
  const tx = dx * dx * (3 - 2 * dx);
  const ty = dy * dy * (3 - 2 * dy);
  const north = sample(left, top, seed) * (1 - tx) + sample(left + 1, top, seed) * tx;
  const south = sample(left, top + 1, seed) * (1 - tx) + sample(left + 1, top + 1, seed) * tx;
  return north * (1 - ty) + south * ty;
}

export function useBackgroundMotion(
  surface: RefObject<HTMLCanvasElement | null>,
  paint: (context: CanvasRenderingContext2D, color: string, time: number) => void,
  color: string,
) {
  const time = useRef(0);

  useEffect(() => {
    const canvas = surface.current;
    const context = canvas?.getContext('2d');
    if (!canvas || !context) return;
    const motion = matchMedia('(prefers-reduced-motion: reduce)');
    let frame = 0;
    let lastStep = -Infinity;

    const update = (now: number) => {
      const step = Math.floor(now / frameInterval);
      if (step !== lastStep) {
        lastStep = step;
        time.current = (now - motionStarted) / 24000;
        paint(context, color, time.current);
      }
      frame = requestAnimationFrame(update);
    };

    const resize = () => {
      canvas.width = canvas.clientWidth;
      canvas.height = canvas.clientHeight;
      paint(context, color, time.current);
    };

    function syncMotion() {
      cancelAnimationFrame(frame);
      if (!motion.matches) frame = requestAnimationFrame(update);
    }

    const observer = new ResizeObserver(resize);
    observer.observe(canvas);
    resize();
    syncMotion();
    motion.addEventListener('change', syncMotion);
    return () => {
      observer.disconnect();
      cancelAnimationFrame(frame);
      motion.removeEventListener('change', syncMotion);
    };
  }, [surface, paint, color]);
}
