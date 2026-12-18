import { HudSprite, type HudSpriteData } from './HudSprite';
import { type KeyboardEvent, type MouseEvent, useEffect, useMemo, useState } from 'react';
import { focusMap } from '../../focus';

export type HealthPart = {
  zone: string;
  mask: string;
  frameWidth: number;
  frameHeight: number;
  x: number;
  y: number;
  width: number;
  height: number;
};
function zoneLabel(zone: string) {
  return zone
    .replace(/^l_/, 'left_')
    .replace(/^r_/, 'right_')
    .split('_')
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(' ');
}

export function picturePoint(ev: MouseEvent<HTMLElement>) {
  const rect = ev.currentTarget
    .querySelector('.HumanToolbar__picture')
    ?.getBoundingClientRect();
  if (!rect || (!ev.detail && ev.type === 'click')) return { x: 16, y: 18 };
  return {
    x: 1 + Math.floor(((ev.clientX - rect.left) * 32) / rect.width),
    y: 32 - Math.floor(((ev.clientY - rect.top) * 32) / rect.height),
  };
}

export function TargetingDoll({
  zone: confirmedZone, zoneMap, parts, sprite, fallbackSprite, target, bleedingZones, fractureZones,
  selectTarget, label = 'Limb health and targeting',
}: {
  zone: string;
  zoneMap: (string | null)[][];
  parts?: HealthPart[];
  sprite?: string;
  fallbackSprite?: HudSpriteData;
  target: boolean;
  bleedingZones?: string[];
  fractureZones?: string[];
  selectTarget: (point: { x: number; y: number }) => void;
  label?: string;
}) {
  const [pending, setPending] = useState<string | null>(null);
  const zone = pending ?? confirmedZone;
  useEffect(() => {
    if (!pending) return;
    if (pending === confirmedZone) {
      setPending(null);
      return;
    }
    const timer = setTimeout(() => setPending(null), 800);
    return () => clearTimeout(timer);
  }, [confirmedZone, pending]);

  function aim(point: { x: number; y: number }) {
    setPending(zoneMap[point.y - 1]?.[point.x - 1] ?? null);
    selectTarget(point);
  }

  const { targetPoints, headBounds } = useMemo(() => {
    const points = new Map<string, { x: number; y: number }>();
    let left = Infinity;
    let right = 0;
    let bottom = Infinity;
    let top = 0;
    for (let y = zoneMap.length - 1; y >= 0; y--) {
      zoneMap[y].forEach((zone, x) => {
        if (zone && !points.has(zone)) points.set(zone, { x: x + 1, y: y + 1 });
        if (zone === 'head' || zone === 'eyes' || zone === 'mouth') {
          left = Math.min(left, x + 1);
          right = Math.max(right, x + 1);
          bottom = Math.min(bottom, y + 1);
          top = Math.max(top, y + 1);
        }
      });
    }
    return { targetPoints: points, headBounds: { left, right, bottom, top } };
  }, [zoneMap]);
  function stepTarget(event: KeyboardEvent<HTMLElement>) {
    if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return;
    const zones = Array.from(targetPoints.keys());
    const index = zones.indexOf(zone);
    const direction = event.key === 'ArrowUp' ? -1 : 1;
    const next = index < 0 ? 0 : (index + direction + zones.length) % zones.length;
    const point = targetPoints.get(zones[next]);
    if (point) {
      event.preventDefault();
      aim(point);
    }
  }

  function headTarget(event: MouseEvent<HTMLButtonElement>) {
    const rect = event.currentTarget.getBoundingClientRect();
    const { left, right, bottom, top } = headBounds;
    const x = Math.min(right, left + Math.floor((event.clientX - rect.left) / rect.width * (right - left + 1)));
    const y = Math.max(bottom, top - Math.floor((event.clientY - rect.top) / rect.height * (top - bottom + 1)));
    return zoneMap[y - 1]?.[x - 1] ? { x, y } : undefined;
  }

  if (!target) {
    return sprite && (
      <div className="HumanToolbar__healthTarget">
        <img className="HumanToolbar__doll" src={sprite} alt="Limb health" />
      </div>
    );
  }

  const selectedPart = ['eyes', 'mouth'].includes(zone) ? 'head' : zone;
  return (
    <div className="HumanToolbar__healthTarget">
      {parts?.length ? (
        <div
          className="HumanToolbar__splitDoll"
          role="group"
          aria-label={label}
          onKeyDown={stepTarget}
        >
          {parts.map((part) => {
            const point = targetPoints.get(part.zone);
            if (!point) return null;
            const frameSize = Math.max(part.frameWidth, part.frameHeight);
            const scaled = (pixels: number) =>
              `calc(var(--doll-size) * ${pixels / frameSize})`;
            const imageSize = `${scaled(part.frameWidth)} ${scaled(part.frameHeight)}`;
            const imagePosition = `${scaled(-part.x)} ${scaled(-part.y)}`;
            const bleeding = bleedingZones?.includes(part.zone);
            const fractured = fractureZones?.includes(part.zone);
            const injury = bleeding
              ? 'bleeding'
              : fractured
                ? 'fracture'
                : undefined;
            const label = [
              zoneLabel(part.zone),
              bleeding && 'Bleeding',
              fractured && 'Fractured',
            ]
              .filter(Boolean)
              .join(' · ');
            const selected = part.zone === selectedPart;
            return (
              <button
                key={part.zone}
                type="button"
                className="HumanToolbar__dollPart"
                aria-label={label}
                title={label}
                aria-pressed={selected}
                data-zone={part.zone}
                data-injury={injury}
                style={{
                  gridArea: part.zone.replaceAll('_', '-'),
                  width: scaled(part.width),
                  height: scaled(part.height),
                }}
                onClick={(event) => {
                  const face = part.zone === 'head' && event.detail ? headTarget(event) : undefined;
                  aim(face ?? point);
                  if (event.detail) focusMap();
                }}
              >
                <span className="HumanToolbar__dollContour">
                  <span
                    className="HumanToolbar__dollPixels"
                    style={{
                      backgroundImage: sprite ? `url("${sprite}")` : undefined,
                      backgroundSize: imageSize,
                      backgroundPosition: imagePosition,
                      maskImage: `url("${part.mask}")`,
                      maskSize: imageSize,
                      maskPosition: imagePosition,
                    }}
                  />
                </span>
              </button>
            );
          })}
        </div>
      ) : (
        <button
          type="button"
          className="HumanToolbar__targetDoll"
          aria-label={`${label} · ${zoneLabel(zone)}`}
          title="Click a body part to target it"
          onKeyDown={stepTarget}
          onClick={(event) => {
            const point = event.detail ? picturePoint(event) : targetPoints.get(zone);
            if (point && zoneMap[point.y - 1]?.[point.x - 1]) {
              aim(point);
              if (event.detail) focusMap();
            }
          }}
        >
          <span className="HumanToolbar__picture">
            {(sprite || fallbackSprite) && <HudSprite sprite={(sprite || fallbackSprite)!} />}
          </span>
        </button>
      )}
    </div>
    );
}
