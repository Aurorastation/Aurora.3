import { describe, expect, it } from 'bun:test';
import { freeStoragePosition, storagePosition } from './storagePosition';

const map = { pos: { x: 235, y: 43 }, size: { x: 989, y: 989 }, statusTop: 974 };
const first = { pos: { x: 338, y: 886 }, size: { x: 324, y: 128 } };

describe('storage window placement', () => {
  it('starts beside Equipment and stacks upward above the inspection bar', () => {
    expect(freeStoragePosition([324, 128], map, [])).toEqual([338, 886]);
    expect(freeStoragePosition([324, 128], map, [first])).toEqual([338, 754]);
  });

  it('waits for garment storage to become visible before placing webbing', async () => {
    const original = Byond.winget;
    let reads = 0;
    Byond.winget = async (id) => {
      if (id === 'mainwindow') return { 'outer-pos': map.pos, 'inner-pos': { x: 0, y: 0 } };
      if (id === 'mapwindow.map') return { pos: { x: 0, y: 0 }, size: map.size };
      if (id === 'mapwindow.status_bar') return { 'is-visible': true, pos: { y: map.statusTop } };
      return { ...first, 'is-visible': ++reads > 1 };
    };
    try {
      expect(await storagePosition([250, 98], ['garment'])).toEqual([338, 784]);
    } finally {
      Byond.winget = original;
    }
  });

  it('aligns a smaller labcoat directly above a full backpack', () => {
    const bag = { pos: { x: 338, y: 784 }, size: { x: 324, y: 230 } };
    expect(freeStoragePosition([250, 98], map, [bag])).toEqual([338, 682]);
  });

  it('reuses gaps and respects a resized bottom window', () => {
    const tall = { pos: { x: 338, y: 802 }, size: { x: 324, y: 212 } };
    const third = { ...first, pos: { x: 338, y: 538 } };
    expect(freeStoragePosition([324, 128], map, [third, tall])).toEqual([338, 670]);
    expect(freeStoragePosition([324, 128], map, [third])).toEqual([338, 886]);
  });

  it('starts a new column on the right when the stack is full', () => {
    const stack = [886, 754, 622, 490, 358, 226, 94].map((y) => ({ ...first, pos: { x: 338, y } }));
    expect(freeStoragePosition([324, 128], map, stack)).toEqual([666, 886]);
  });

  it('clears right-docked equipment and falls back on narrow maps', () => {
    expect(freeStoragePosition([210, 215], map, [], true)).toEqual([238, 799]);
    const narrow = { ...map, size: { x: 300, y: 989 } };
    expect(freeStoragePosition([210, 215], narrow, [])).toEqual([238, 799]);
  });
});
