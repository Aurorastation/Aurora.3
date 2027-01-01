import { useCallback, useMemo, useRef } from 'react';
import { backgroundSeed, noise, sample, useBackgroundMotion } from './backgroundMotion';

const sheetPositions = [
  { x: 0.23, y: -0.04, width: 0.52, height: 0.37 },
  { x: 0.68, y: 0.10, width: 0.47, height: 0.36 },
  { x: 0.02, y: 0.51, width: 0.42, height: 0.33 },
  { x: 0.95, y: 0.48, width: 0.44, height: 0.38 },
  { x: 0.27, y: 0.99, width: 0.47, height: 0.38 },
  { x: 0.77, y: 1.04, width: 0.51, height: 0.32 },
];

function makeSheets(seed: number) {
  return sheetPositions.map(({ x, y, width, height }, index) => ({
    x: x + (sample(index, 1, seed) - 0.5) * 0.18,
    y: y + (sample(index, 2, seed) - 0.5) * 0.18,
    opacity: 0.09 + sample(index, 3, seed) * 0.07,
    points: Array.from({ length: 14 }, (_, point) => {
      const angle = point * Math.PI * 2 / 14;
      const radius = 0.65 + sample(point, index, seed + 7) * 0.65;
      return { x: Math.cos(angle) * radius * width, y: Math.sin(angle) * radius * height };
    }),
  }));
}

function paintPaper(
  context: CanvasRenderingContext2D,
  color: string,
  time: number,
  sheets: ReturnType<typeof makeSheets>,
  seed: number,
) {
  const { width, height } = context.canvas;
  context.clearRect(0, 0, width, height);
  context.fillStyle = color;

  for (const [index, sheet] of sheets.entries()) {
    const x = sheet.x + (noise(time, index, seed + 29) - 0.5) * 0.12;
    const y = sheet.y + (noise(time, index, seed + 47) - 0.5) * 0.12;
    const points = sheet.points.map((point, pointIndex) => {
      const stretch = 0.85 + noise(time, pointIndex, seed + index * 31) * 0.3;
      return { x: (x + point.x * stretch) * width, y: (y + point.y * stretch) * height };
    });
    const first = points[0];
    const last = points[points.length - 1];
    context.beginPath();
    context.moveTo((first.x + last.x) / 2, (first.y + last.y) / 2);
    for (const [pointIndex, point] of points.entries()) {
      const next = points[(pointIndex + 1) % points.length];
      context.quadraticCurveTo(point.x, point.y, (point.x + next.x) / 2, (point.y + next.y) / 2);
    }
    context.closePath();
    context.globalAlpha = sheet.opacity;
    context.fill();
  }
}

export function SidebarCutPaper({ color, intensity, variant }: {
  color: string;
  intensity: number;
  variant: number;
}) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const seed = backgroundSeed + variant * 1009;
  const sheets = useMemo(() => makeSheets(seed), [seed]);
  const paint = useCallback(
    (context: CanvasRenderingContext2D, tint: string, time: number) => paintPaper(context, tint, time, sheets, seed),
    [sheets, seed],
  );
  useBackgroundMotion(canvas, paint, color);

  return (
    <div
      className="HumanToolbar__background"
      data-renderer="cut-paper"
      style={{ opacity: intensity / 140 }}
      aria-hidden="true"
    >
      <canvas ref={canvas} />
    </div>
  );
}
