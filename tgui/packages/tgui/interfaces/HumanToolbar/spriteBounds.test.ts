import { describe, expect, it } from 'bun:test';
import { fittedViewBox, visibleBounds } from './spriteBounds';

describe('storage sprite framing', () => {
  it('measures partial alpha and includes the last visible pixel', () => {
    const pixels = new Uint8ClampedArray(4 * 3 * 4);
    pixels[7] = 1;
    pixels[43] = 255;
    expect(visibleBounds(pixels, 4)).toEqual({
      left: 1,
      top: 0,
      right: 3,
      bottom: 3,
    });
    expect(visibleBounds(pixels.fill(0), 4)).toBeNull();
  });

  it('keeps a penlight smaller than a kit at every charge level', () => {
    const tile = { x: 0, y: 0, w: 32, h: 32 };
    const bounds = new Map([
      ['penlight', { left: 10, top: 10, right: 22, bottom: 22 }],
      ['kit', { left: 9, top: 8, right: 24, bottom: 23 }],
      ['charge', { left: 12, top: 12, right: 13, bottom: 14 }],
    ]);
    expect(fittedViewBox([{ ...tile, src: 'penlight' }], bounds)).toBe('4 -28 24 24');
    const layers = [{ ...tile, src: 'kit' }];
    for (let charge = 0; charge < 5; charge++) {
      layers.push({ ...tile, src: 'charge', x: 2 * charge });
      expect(fittedViewBox(layers, bounds)).toBe('4.5 -28.5 24 24');
    }
  });

  it('fits the whole appearance once all frames have loaded', () => {
    const base = { src: 'base', x: 0, y: 0, w: 32, h: 32 };
    const overlay = { src: 'label', x: -2, y: 30, w: 8, h: 8 };
    const bounds = new Map([
      ['base', { left: 8, top: 5, right: 24, bottom: 24 }],
    ]);
    expect(fittedViewBox([base], bounds)).toBe('4 -29.5 24 24');
    expect(fittedViewBox([base, overlay], bounds)).toBeUndefined();
    bounds.set('label', { left: 0, top: 1, right: 5, bottom: 7 });
    expect(fittedViewBox([base, overlay], bounds)).toBe('-3.5 -37 29 29');
  });
});
