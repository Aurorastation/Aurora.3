import { describe, expect, it } from 'bun:test';
import { openingGrid, storageGrid } from './storageGrid';

const kit = { ref: 'kit', usage: 4 };
const pda = { ref: 'pda', usage: 2 };

describe('storage grid placement', () => {
  it('keeps a two-cell item where it was previewed across updates and removals', () => {
    const initial = storageGrid([kit], 7, 24, new Map());
    const preview = initial.preview(12, 2, pda.ref)!;
    expect(preview).toEqual({ start: 12, span: 2 });
    const saved = new Map(initial.positions).set(pda.ref, preview);
    const placed = storageGrid([kit, pda], 7, 22, saved);
    expect(placed.positions.get(pda.ref)).toEqual(preview);
    expect(placed.vacant.length).toBe(22);
    expect(storageGrid([pda], 7, 26, placed.positions).positions.get(pda.ref)).toEqual(preview);
  });

  it('slides left at row edges and avoids existing items', () => {
    const grid = storageGrid([kit], 7, 24, new Map());
    expect(grid.preview(13, 2, pda.ref)).toEqual({ start: 12, span: 2 });
    expect(grid.preview(6, 2, pda.ref)).toEqual({ start: 5, span: 2 });
    expect(grid.preview(4, 4, 'box')).toEqual({ start: 4, span: 4, vertical: true });
  });

  it('uses either end of a vertical gap and restores the footprint', () => {
    const items = Array.from({ length: 6 }, (_, i) => ({ ref: String(i), usage: 2 }));
    const box = openingGrid(items, 14, 2, {});
    const vertical = { start: 6, span: 2, vertical: true };
    expect(box.preview(6, 2, 'pda')).toEqual(vertical);
    expect(box.preview(13, 2, 'pda')).toEqual(vertical);
    const full = openingGrid([...items, pda], 14, 0, { pda: { start: 6, vertical: true } });
    expect(full.positions.get('pda')).toEqual(vertical);
    expect(full.height).toBe(box.height);
    expect(full.vacant).toEqual([]);
    expect(full.positions.get('5')).toEqual(box.positions.get('5'));
  });

  it('rejects separated cells without inventing a third row', () => {
    const items = Array.from({ length: 6 }, (_, i) => ({ ref: String(i), usage: 2 }));
    const box = openingGrid(items, 14, 2, { 2: 5 });
    expect(box.vacant).toEqual([4, 13]);
    expect(box.preview(4, 2, 'gauze')).toBeNull();
    expect(box.preview(13, 2, 'gauze')).toBeNull();
    expect(box.blockedPreview(4, 2)).toEqual({ start: 4, span: 2 });
    expect(box.blockedPreview(13, 2)).toEqual({ start: 12, span: 2 });
    expect(box.blockedPreview(14, 2)).toBeNull();
    expect(box.preview(12, 2, 'gauze')).toBeNull();
    expect(box.blockedPreview(12, 2)).toEqual({ start: 12, span: 2 });
    expect(box.preview(13, 1, 'small')).toEqual({ start: 13, span: 1 });
    expect(box.preview(4, 2, '0')).toBeNull();
  });

  it('moves a growing group to its preview without displacing adjacent items', () => {
    const grid = storageGrid([kit, pda], 7, 22, new Map());
    const preview = grid.preview(8, 1, kit.ref)!;
    const updated = storageGrid([{ ...kit, usage: 5 }, pda], 7, 21, grid.positions);
    expect(updated.positions.get(kit.ref)).toEqual(preview);
    expect(updated.positions.get(pda.ref)).toEqual(grid.positions.get(pda.ref));
  });

  it('respects capacity, grouped stacks and narrow windows', () => {
    const grid = storageGrid([kit], 7, 1, new Map());
    expect(grid.preview(4, 2, pda.ref)).toBeNull();
    expect(grid.preview(4, 1, kit.ref)).toEqual({ start: 0, span: 5 });
    expect(storageGrid([], 3, 8, new Map()).preview(1, 8, 'box')).toEqual({ start: 0, span: 3 });
  });
});

describe('opening storage', () => {
  it('sizes a labcoat for one row and a backpack for four', () => {
    const coat = openingGrid([], 2, 2, {});
    const bag = openingGrid([kit], 28, 24, {});
    expect([coat.width, coat.height]).toEqual([228, 84]);
    expect([bag.width, bag.height]).toEqual([316, 216]);
  });

  it('restores scattered placements and ignores missing or invalid items', () => {
    const bag = openingGrid([kit, pda], 28, 22, { kit: 0, pda: 19, gone: 10 });
    expect(bag.positions.get('pda')).toEqual({ start: 19, span: 2 });
    expect(bag.positions.size).toBe(2);
    expect(openingGrid([kit], 28, 24, { kit: -1 }).positions.get('kit')?.start).toBe(0);
    expect(openingGrid([kit], 28, 24, {}).positions.get('kit')?.start).toBe(0);
  });

  it('returns every removed pair to its original cells, skipping row padding', () => {
    const starts = [0, 2, 4, 7, 9];
    const items = starts.map((start) => ({ ref: String(start), usage: 2 }));
    const cells = Object.fromEntries(items.map(({ ref }) => [ref, Number(ref)]));
    for (const item of items) {
      const rest = items.filter((other) => other !== item);
      const grid = openingGrid(rest, 10, 2, cells, [6]);
      const start = Number(item.ref);
      expect(grid.vacant).toEqual([start, start + 1]);
      expect(grid.preview(start + 1, 2, item.ref)).toEqual({ start, span: 2 });
      expect(grid.preview(6, 1, item.ref)).toBeNull();
      expect(grid.height).toBe(128);
    }
  });

  it('allows an extra row when horizontal items cannot pack tightly', () => {
    const items = ['a', 'b', 'c'].map((ref) => ({ ref, usage: 4 }));
    expect(openingGrid(items, 14, 2, {}).height).toBe(172);
  });
});
