import { fitFrame, fittedViewBox } from './spriteBounds';
import { memo, type SyntheticEvent, useId } from 'react';

type Tint = string | number[];
export type Layer = {
  src: string;
  x: number;
  y: number;
  w: number;
  h: number;
  opacity?: number;
  tints?: Tint[];
};

export type HudSpriteData = string | { id: number; layers: Layer[] };

// BYOND stores colour matrices by input channel. SVG uses output rows,
// including a final column for the constant offsets.
function matrix(tint: Tint) {
  if (typeof tint === 'string') {
    const hex = tint.slice(1);
    const full = hex.length <= 4 ? hex.replace(/./g, '$&$&') : hex;
    if (!/^[a-f\d]{6}([a-f\d]{2})?$/i.test(full)) return undefined;
    const [r, g, b, a] = (full + 'ff')
      .match(/../g)!
      .map((pair) => parseInt(pair, 16) / 255);
    return [r, 0, 0, 0, 0, 0, g, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, a, 0].join(
      ' ',
    );
  }
  const size = tint.length <= 12 ? 3 : 4;
  const values: number[] = [];
  for (let row = 0; row < 4; row++) {
    for (let col = 0; col < 5; col++) {
      if (row === 3 && size === 3) values.push(col === 3 ? 1 : 0);
      else if (col === 3 && size === 3) values.push(0);
      else values.push(tint[(col === 4 ? size : col) * size + row] ?? 0);
    }
  }
  return values.join(' ');
}

// A HUD update can overtake browse_rsc on first use. Retry just the
// missing frame without delaying input or rebuilding the other layers.
function retryFrame(event: SyntheticEvent<HTMLImageElement | SVGImageElement>) {
  const frame = event.currentTarget;
  const attr = frame.tagName === 'IMG' ? 'src' : 'href';
  const url = frame.getAttribute(attr);
  if (!url || url.startsWith('data:')) return;
  frame.style.visibility = 'hidden';
  const attempt = Number(frame.dataset.retry || 0);
  if (attempt >= 5) return;
  frame.dataset.retry = String(attempt + 1);
  setTimeout(() => {
    if (!frame.isConnected || frame.getAttribute(attr) !== url) return;
    frame.removeAttribute(attr);
    frame.setAttribute(attr, url);
  }, 100 * 2 ** attempt);
}

function showFrame(event: SyntheticEvent<HTMLImageElement | SVGImageElement>) {
  const frame = event.currentTarget;
  if (frame.dataset.retry) {
    delete frame.dataset.retry;
    frame.style.visibility = '';
  }
}

// TGUI deserializes fresh objects on every update. The server's appearance
// id stays stable across updates, including when the player changes hands.
export const HudSprite = memo(
  function HudSprite({ sprite, fit }: { sprite: HudSpriteData; fit?: boolean }) {
    const prefix = useId();
    if (typeof sprite === 'string')
      return <img src={sprite} alt="" draggable={false} />;
    const { layers } = sprite;
    if (!layers.length) return null;
    const [base] = layers;
    if (!fit && layers.length === 1 && !base.tints && !base.x && !base.y) {
      return (
        <img
          key={base.src}
          onError={retryFrame}
          onLoad={showFrame}
          src={base.src}
          alt=""
          draggable={false}
          style={{ opacity: base.opacity }}
        />
      );
    }

    const fitted = fit ? fittedViewBox(layers) : undefined;
    // BYOND positions from the bottom left. Include parts outside the tile.
    let left = 0,
      bottom = 0,
      right = 32,
      top = 32;
    for (const layer of layers) {
      left = Math.min(left, layer.x);
      bottom = Math.min(bottom, layer.y);
      right = Math.max(right, layer.x + layer.w);
      top = Math.max(top, layer.y + layer.h);
    }
    return (
      <svg
        key={fit ? sprite.id : undefined}
        className="HudSprite"
        aria-hidden="true"
        pointerEvents="none"
        viewBox={fitted ?? [left, -top, right - left, top - bottom].join(' ')}
      >
        {layers.map(({ src, w, h, x, y, opacity, tints }, index) => {
          const filter = prefix + '-' + index;
          return (
            <g key={index} opacity={opacity}>
              {tints && (
                <filter id={filter} colorInterpolationFilters="sRGB">
                  {tints.map((tint, i) => (
                    <feColorMatrix
                      key={i}
                      type="matrix"
                      values={matrix(tint)}
                    />
                  ))}
                </filter>
              )}
              <image
                key={src}
                onError={retryFrame}
                onLoad={(event) => {
                  showFrame(event);
                  if (fit && !fitted) {
                    fitFrame(event.currentTarget, layers[index], layers);
                  }
                }}
                href={src}
                width={w}
                height={h}
                x={x}
                y={-y - h}
                filter={tints ? 'url(#' + filter + ')' : undefined}
              />
            </g>
          );
        })}
      </svg>
    );
  },
  (prev, next) =>
    prev.fit === next.fit &&
    (prev.sprite === next.sprite ||
      (typeof prev.sprite !== 'string' &&
        typeof next.sprite !== 'string' &&
        prev.sprite.id === next.sprite.id)),
);
