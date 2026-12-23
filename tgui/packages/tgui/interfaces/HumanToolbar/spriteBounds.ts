import type { Layer } from './HudSprite';

type Bounds = { left: number; top: number; right: number; bottom: number };

// Frame URLs are content-addressed. Cache only the outer edges, never pixels.
const frames = new Map<string, Bounds | null>();
let context: CanvasRenderingContext2D | null;

export function visibleBounds(pixels: Uint8ClampedArray, width: number) {
  let left = width;
  let top = Infinity;
  let right = 0;
  let bottom = 0;
  for (let i = 3; i < pixels.length; i += 4) {
    if (!pixels[i]) continue;
    const pixel = i >> 2;
    const x = pixel % width;
    const y = Math.floor(pixel / width);
    left = Math.min(left, x);
    top = Math.min(top, y);
    right = Math.max(right, x + 1);
    bottom = Math.max(bottom, y + 1);
  }
  return right ? { left, top, right, bottom } : null;
}

function measure(image: SVGImageElement, { w, h }: Layer) {
  // Keep the full frame for oversized or cross-origin assets.
  if (w * h <= 128 * 128) {
    try {
      context ??= document.createElement('canvas').getContext('2d', {
        willReadFrequently: true,
      });
      if (context) {
        context.canvas.width = w;
        context.canvas.height = h;
        context.drawImage(image, 0, 0, w, h);
        return visibleBounds(context.getImageData(0, 0, w, h).data, w);
      }
    } catch {
      // Some asset hosts allow display but not canvas readback.
      context = null;
    }
  }
  return { left: 0, top: 0, right: w, bottom: h };
}

export function fittedViewBox(
  layers: Layer[],
  cache: ReadonlyMap<string, Bounds | null> = frames,
) {
  let left = Infinity;
  let top = Infinity;
  let right = -Infinity;
  let bottom = -Infinity;
  for (const { src, x, y, h } of layers) {
    const bounds = cache.get(src);
    if (bounds === undefined) return; // Wait for every overlay.
    if (!bounds) continue;
    left = Math.min(left, x + bounds.left);
    top = Math.min(top, -y - h + bounds.top);
    right = Math.max(right, x + bounds.right);
    bottom = Math.max(bottom, -y - h + bounds.bottom);
  }
  if (right <= left) return;

  // The storage viewport is 36px. Leave at least 24 source pixels in view
  // so small items share a 1.5x scale and larger items still fit in full.
  const size = Math.max(24, right - left, bottom - top);
  return [(left + right - size) / 2, (top + bottom - size) / 2, size, size].join(' ');
}

export function fitFrame(image: SVGImageElement, layer: Layer, layers: Layer[]) {
  if (!frames.has(layer.src)) {
    if (frames.size >= 1024) frames.delete(frames.keys().next().value!);
    frames.set(layer.src, measure(image, layer));
  }
  const box = fittedViewBox(layers);
  if (box) image.ownerSVGElement?.setAttribute('viewBox', box);
}
