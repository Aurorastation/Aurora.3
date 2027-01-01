type Point = [number, number];
type Vector = { x: number; y: number };
type Rect = { pos: Vector; size: Vector };

const gap = 4;
export const equipmentWidth = 96;

// Use the drawn view inside any letterboxing and clear the inspection bar.
export function inventoryEdges(size: Vector, view = size, statusTop = size.y) {
  return {
    inset: Math.max(0, Math.ceil((size.x - view.x) / 2)) + 3,
    bottom: Math.min(size.y, statusTop, Math.floor((size.y + view.y) / 2)) - 3,
  };
}

export function freeStoragePosition(
  [width, height]: Point,
  map: Rect & { view?: Vector; statusTop?: number },
  occupied: Rect[],
  dockRight = false,
): Point {
  const edges = inventoryEdges(map.size, map.view, map.statusTop);
  const bottom = map.pos.y + edges.bottom;
  const inset = map.size.x - 2 * edges.inset >= width ? edges.inset : 0;
  // Leave the drawer clear even if it's opened after the storage windows.
  const available = map.size.x - 2 * inset;
  const reserve = available >= equipmentWidth + gap + width ? equipmentWidth + gap : 0;
  const left = map.pos.x + inset + (dockRight ? 0 : reserve);
  const right = map.pos.x + map.size.x - inset - (dockRight ? reserve : 0);
  const byBottom = [...occupied].sort(
    (a, b) => b.pos.y + b.size.y - (a.pos.y + a.size.y),
  );
  const columns = [left, ...occupied.map(({ pos, size }) => pos.x + size.x + gap)];
  for (const x of columns.sort((a, b) => a - b)) {
    if (x < left || x + width > right) continue;
    let y = bottom;
    for (const other of byBottom) {
      if (other.pos.x >= x + width + gap || other.pos.x + other.size.x + gap <= x) continue;
      if (other.pos.y + other.size.y + gap <= y - height) break;
      y = Math.min(y, other.pos.y - gap);
    }
    if (y - height >= map.pos.y) return [x, y - height];
  }
  return [left, Math.max(map.pos.y, bottom - height)];
}

// The main window's ordinary pos is the restored position when maximized.
export async function screenMapBounds() {
  const [main, map, status] = await Promise.all([
    Byond.winget('mainwindow', ['outer-pos', 'inner-pos']),
    Byond.winget('mapwindow.map', ['pos', 'size', 'view-size']),
    Byond.winget('mapwindow.status_bar', ['pos', 'is-visible']),
  ]);
  const outer = main['outer-pos'];
  const inner = main['inner-pos'];
  const x = outer?.x + inner?.x + map.pos?.x;
  const y = outer?.y + inner?.y + map.pos?.y;
  if (!Number.isFinite(x + y) || !map.size?.x || !map.size?.y) return;
  const top = status?.pos?.y - map.pos.y;
  const statusTop = status?.['is-visible'] && top > 0 ? top : map.size.y;
  return { pos: { x, y }, size: map.size, view: map['view-size'], statusTop };
}

// A garment and its webbing can open in the same tick. Only earlier windows
// are listed, so wait briefly for their native geometry without a circular wait.
async function earlierWindow(id: string) {
  const deadline = performance.now() + 400;
  while (true) {
    const rect = await Byond.winget(id, ['pos', 'size', 'is-visible']);
    if (rect['is-visible'] || performance.now() >= deadline) return rect;
    await new Promise((resolve) => setTimeout(resolve, 16));
  }
}

export async function storagePosition(
  size: Point,
  windows: string[],
  dockRight = false,
): Promise<Point | undefined> {
  const [map, ...others] = await Promise.all([
    screenMapBounds(),
    ...windows.map(earlierWindow),
  ]);
  if (!map) return;
  const occupied = others
    .filter((w) => w['is-visible'] && w.pos && w.size)
    .map(({ pos, size }) => ({ pos, size }));
  return freeStoragePosition(size, map, occupied, dockRight);
}
