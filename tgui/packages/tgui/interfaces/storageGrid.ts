type Entry = { ref: string; usage?: number };
export type Placement = { start: number; span: number; vertical?: boolean };
export type Positions = Map<string, Placement>;

export type SavedCells = Record<string, number | { start: number; vertical: true }>;

// A reused browser can start at 1x1. Size the first frame from the bag,
// including holes in the saved layout. Browser dimensions never affect cells.
export function openingGrid(
  items: Entry[],
  limit: number,
  free: number,
  cells: SavedCells,
  padding: number[] = [],
) {
  const columns = Math.max(5, Math.min(7, Math.ceil(limit)));
  // 42px cells with 2px between them, 4px padding and a 1px frame per side.
  const extent = (count: number) => count * 44 - 2 + 10;
  const width = extent(columns);
  const saved: Positions = new Map();
  for (const item of items) {
    const cell = cells?.[item.ref];
    const start = typeof cell === 'number' ? cell : cell?.start;
    // Only restore coordinates supplied for items still in this container.
    if (Number.isInteger(start) && start >= 0 && start < Math.max(limit, items.length) * columns) {
      const span = cellSpan(item.usage, columns);
      saved.set(item.ref, typeof cell === 'number' ? { start, span } : { start, span, vertical: true });
    }
  }
  const grid = storageGrid(items, columns, free, saved, padding);
  const { positions, vacant } = grid;
  let end = (vacant[vacant.length - 1] ?? -1) + 1;
  for (const { start, span, vertical } of positions.values()) {
    end = Math.max(end, start + (span - 1) * (vertical ? columns : 1) + 1);
  }
  const rows = Math.max(1, Math.ceil(end / columns));
  return { columns, width, height: 32 + extent(rows), ...grid };
}

function cellSpan(usage = 1, columns: number) {
  return Math.min(columns, Math.max(1, Math.ceil(usage)));
}

// Capacity and membership always come from the server.
export function storageGrid(
  items: Entry[],
  columns: number,
  free: number,
  previous: Positions,
  padding: number[] = [],
) {
  const positions: Positions = new Map();
  const occupied = new Set(padding);

  function fits(start: number, span: number, ignore?: Placement, vertical = false) {
    if (start < 0 || (!vertical && start % columns + span > columns)) return false;
    for (let i = 0; i < span; i++) {
      const index = start + i * (vertical ? columns : 1);
      if (ignore) {
        const offset = (index - ignore.start) / (ignore.vertical ? columns : 1);
        if (Number.isInteger(offset) && offset >= 0 && offset < ignore.span) continue;
      }
      if (occupied.has(index)) return false;
    }
    return true;
  }

  function firstFit(span: number, ignore?: Placement) {
    let start = 0;
    while (!fits(start, span, ignore)) start++;
    return start;
  }

  function put(ref: string, placement: Placement) {
    positions.set(ref, placement);
    const { start, span, vertical } = placement;
    for (let i = 0; i < span; i++) occupied.add(start + i * (vertical ? columns : 1));
  }

  // Keep confirmed items in place before packing new or resized items.
  for (const item of items) {
    const old = previous.get(item.ref);
    const span = cellSpan(item.usage, columns);
    if (old?.span === span && fits(old.start, span, undefined, old.vertical)) put(item.ref, old);
  }
  for (const item of items) {
    if (positions.has(item.ref)) continue;
    const span = cellSpan(item.usage, columns);
    const old = previous.get(item.ref);
    put(item.ref, { start: old && fits(old.start, span) ? old.start : firstFit(span), span });
  }

  const vacant: number[] = [];
  for (let i = 0; vacant.length < Math.floor(free); i++) {
    if (!occupied.has(i)) vacant.push(i);
  }

  const freeCells = new Set(vacant);

  function preview(cell: number, usage: number, ref: string): Placement | null {
    if (usage <= 0 || usage > free || !freeCells.has(cell)) return null;
    const group = positions.get(ref);
    const span = cellSpan(usage + (group?.span ?? 0), columns);
    if (group) {
      const vertical = group.vertical && fits(group.start, span, group, true);
      const start = vertical || (!group.vertical && fits(group.start, span, group))
        ? group.start
        : firstFit(span, group);
      // A growing stack may reuse its own cells, but cannot add new rows.
      for (let i = 0; i < span; i++) {
        const index = start + i * (vertical ? columns : 1);
        if (!occupied.has(index) && !freeCells.has(index)) return null;
      }
      return vertical ? { start, span, vertical: true } : { start, span };
    }
    // At a right edge, slide left far enough to include the hovered cell.
    for (let start = cell; start > cell - span; start--) {
      if (fits(start, span) && start + span - 1 <= vacant[vacant.length - 1]) {
        return { start, span };
      }
    }
    // Try both ends of a vertical gap within the existing cells.
    for (let offset = 0; offset < span; offset++) {
      const start = cell - offset * columns;
      if (start + (span - 1) * columns <= vacant[vacant.length - 1]
        && fits(start, span, undefined, true)) {
        return { start, span, vertical: true };
      }
    }
    return null;
  }

  // Display only. A blocked footprint can overlap items, never create grid cells.
  function blockedPreview(cell: number, usage: number): Placement | null {
    if (padding.includes(cell) || (!freeCells.has(cell) && !occupied.has(cell))) return null;
    const span = cellSpan(usage, columns);
    const rowEnd = cell - cell % columns + columns;
    for (let start = Math.min(cell, rowEnd - span); start > cell - span; start--) {
      if (start < rowEnd - columns) break;
      if (!padding.some((gap) => gap >= start && gap < start + span)) {
        return { start, span };
      }
    }
    return null;
  }

  return { positions, vacant, preview, blockedPreview };
}
