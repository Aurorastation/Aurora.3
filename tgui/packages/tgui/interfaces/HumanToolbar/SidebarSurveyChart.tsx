import { useEffect, useRef } from 'react';
import { backgroundSeed as chartSeed, noise, sample, useBackgroundMotion } from './backgroundMotion';

const stationCount = 6;
const sectorShades = [
  [29, 39, 49, 63, 75],
  [37, 39, 47, 58, 73],
  [27, 35, 42, 52, 63],
];

function terrain(x: number, y: number, seed: number) {
  const u = x / 80;
  const v = y / 80;
  // Bend the broad fields before adding the smaller patches.
  const dx = (noise(u * 1.4, v * 1.4, seed + 3) - 0.5) * 1.6;
  const dy = (noise(u * 1.5, v * 1.5, seed + 9) - 0.5) * 1.6;
  return noise(u + dx, v + dy, seed) * 0.61
    + noise(u * 2.35 + dx, v * 2.35 + dy, seed + 1) * 0.28
    + noise(u * 6.2, v * 6.2, seed + 2) * 0.11;
}

function makeBorder(index: number, center: number) {
  return Array.from({ length: 5 }, (_, point) => (
    center + (sample(point, index, chartSeed) - 0.5) * 0.25
  ));
}

const upperBorder = makeBorder(11, 0.24);
const lowerBorder = makeBorder(19, 0.7);

function borderY(points: number[], position: number) {
  const index = Math.floor(position);
  return points[index] + (points[index + 1] - points[index]) * (position - index);
}

function paintTerrain(canvas: HTMLCanvasElement, color: string, light: boolean) {
  const { clientWidth: width, clientHeight: height } = canvas;
  if (width < 2 || height < 2) return;
  const context = canvas.getContext('2d');
  if (!context) return;
  canvas.width = width;
  canvas.height = height;

  const image = context.createImageData(width, height);
  const tint = [1, 3, 5].map((start) => parseInt(color.slice(start, start + 2), 16));
  const average = (tint[0] + tint[1] + tint[2]) / 3;
  const channels = tint.map((value) => 1 + (value - average) / 106);
  const palette = sectorShades.map((shades) => shades.map((shade) => (
    channels.map((channel) => light
      ? 255 - (shade * (2 - channel) - 21) * 0.23
      : 21 + (shade * channel - 21) * 0.23)
  )));
  for (let column = 0; column < width; column++) {
    const x = column / width;
    const top = borderY(upperBorder, x * (upperBorder.length - 1));
    const bottom = borderY(lowerBorder, x * (lowerBorder.length - 1));
    for (let row = 0; row < height; row++) {
      const y = row / height;
      const sector = y < top ? 0 : y > bottom ? 2 : 1;
      const value = terrain(x * 279, y * 352, chartSeed);
      const band = value < 0.32 ? 0 : value < 0.44 ? 1 : value < 0.55 ? 2 : value < 0.66 ? 3 : 4;
      const [red, green, blue] = palette[sector][band];
      const offset = (row * width + column) * 4;
      image.data[offset] = red;
      image.data[offset + 1] = green;
      image.data[offset + 2] = blue;
      image.data[offset + 3] = 255;
    }
  }
  context.putImageData(image, 0, 0);

  context.beginPath();
  for (const border of [upperBorder, lowerBorder]) {
    context.moveTo(0, border[0] * height);
    for (let i = 1; i < border.length; i++) {
      context.lineTo(i * width / (border.length - 1), border[i] * height);
    }
  }
  context.strokeStyle = light ? '#ffffff80' : '#0f0f0f7a';
  context.stroke();
}

const stationAnchors = Array.from({ length: stationCount }, (_, index) => ({
  x: (index % 2 + 0.18 + sample(index, 31, chartSeed) * 0.64) / 2,
  y: (Math.floor(index / 2) + 0.18 + sample(index, 53, chartSeed) * 0.64) / 3,
  speed: 0.7 + sample(index, 79, chartSeed) * 0.6,
}));

const links = stationAnchors.flatMap((_, origin) => (
  stationAnchors.slice(origin + 1).map((_, index) => {
    const target = origin + index + 1;
    return { origin, target, reach: 0.3 + sample(origin, target, chartSeed) * 0.27 };
  })
));

function paintNetwork(context: CanvasRenderingContext2D, color: string, time: number) {
  const { width, height } = context.canvas;
  const stations = stationAnchors.map(({ x, y, speed }, index) => ({
    x: x + (noise(time * speed, index * 4, chartSeed + 21) - 0.5) * 0.16,
    y: y + (noise(time * speed, index * 4, chartSeed + 41) - 0.5) * 0.12,
  }));
  context.clearRect(0, 0, width, height);
  context.strokeStyle = color;
  for (const { origin, target, reach } of links) {
    const a = stations[origin];
    const b = stations[target];
    const distance = Math.hypot((a.x - b.x) * 0.8, a.y - b.y);
    const strength = Math.max(0, Math.min(1, (reach - distance) / 0.16));
    if (!strength) continue;
    context.globalAlpha = strength * 0.25;
    context.beginPath();
    context.moveTo(a.x * width, a.y * height);
    context.lineTo(b.x * width, b.y * height);
    context.stroke();
  }
  context.globalAlpha = 0.30;
  for (const { x, y } of stations) {
    context.beginPath();
    context.arc(x * width, y * height, 2.5, 0, Math.PI * 2);
    context.stroke();
  }
}

export function SidebarSurveyChart({ color, intensity, light }: {
  color: string;
  intensity: number;
  light: boolean;
}) {
  const land = useRef<HTMLCanvasElement>(null);
  const network = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = land.current;
    if (!canvas) return;
    let timer: number;
    const schedulePaint = () => {
      window.clearTimeout(timer);
      timer = window.setTimeout(() => paintTerrain(canvas, color, light), 180);
    };
    const observer = new ResizeObserver(schedulePaint);
    observer.observe(canvas);
    schedulePaint();
    return () => {
      observer.disconnect();
      window.clearTimeout(timer);
    };
  }, [color, light]);

  useBackgroundMotion(network, paintNetwork, color);

  return (
    <div
      className="HumanToolbar__background"
      data-renderer="survey-chart"
      style={{ opacity: intensity / 70 }}
      aria-hidden="true"
    >
      <canvas ref={land} />
      <canvas ref={network} />
    </div>
  );
}
