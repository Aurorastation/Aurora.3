import { useLayoutEffect, useRef, useState } from 'react';
import { suspendStart } from '../../events/handlers/suspense';
import { useInventoryOpacity } from '../menuOpacity';
import { windowAlpha } from '../../layouts/Layout';
import { focusMap } from '../../focus';
import { equipmentWidth, inventoryEdges, screenMapBounds } from '../storagePosition';

type Size = { x: number; y: number };
type Bounds = { left: number; bottom: number; width: number; height: number };

// The map control can include letterboxing. Hit-test the player tile in the
// drawn view, using the same screen coordinates as the floating drawer.
export function onPlayerTile(
  map: { pos: Size; size: Size; view: Size },
  [columns, rows]: [number, number],
  point: Size,
) {
  if (!map.view?.x || !map.view.y || columns < 1 || rows < 1) return false;
  const x = point.x - map.pos.x;
  const y = point.y - map.pos.y;
  if (x < 0 || y < 0 || x >= map.size.x || y >= map.size.y) return false;
  const col = (x - (map.size.x - map.view.x) / 2) * columns / map.view.x;
  const row = (y - (map.size.y - map.view.y) / 2) * rows / map.view.y;
  return Math.floor(col) === Math.ceil(columns / 2) - 1 &&
    Math.floor(row) === Math.floor(rows / 2);
}

export function drawerBounds(
  map: Size,
  view: Size,
  columns: number,
  rows: number,
  origin: Size = { x: 0, y: 0 },
  dockRight = false,
  statusTop = map.y,
): Bounds | null {
  if (
    !(
      map?.x > 0 &&
      map?.y > 0 &&
      view?.x > 0 &&
      view?.y > 0 &&
      columns > 0 &&
      rows > 0
    )
  ) {
    return null;
  }
  const tileX = view.x / columns;
  const tileY = view.y / rows;
  const mapLeft = (map.x - view.x) / 2;
  const mapTop = (map.y - view.y) / 2;
  const { inset: left, bottom } = inventoryEdges(map, view, statusTop);
  const top = Math.max(0, Math.ceil(mapTop)) + 3;
  // Use the nearer edge of the central tile, including on even-sized views.
  const centerLeft = mapLeft + (Math.ceil(columns / 2) - 1) * tileX;
  const centerBottom = mapTop + (Math.floor(rows / 2) + 1) * tileY;
  let width = Math.min(equipmentWidth, Math.floor(centerLeft) - left - 4);
  let height = Math.min(424, bottom - top);
  if (width < equipmentWidth && bottom - centerBottom > 120) {
    width = Math.min(
      equipmentWidth,
      Math.floor(Math.min(map.x, mapLeft + view.x)) - left - 4,
    );
    height = Math.min(height, bottom - Math.ceil(centerBottom) - 4);
  }
  return width > 0 && height > 0
    ? { left: origin.x + (dockRight ? map.x - left - width : left), bottom: bottom + origin.y, width, height }
    : null;
}

// The pool keeps this browser's bundle loaded, but each mount gets fresh slots.
let drawerPainted = false;

export function useEquipmentDrawer(
  [columns, rows]: [number, number],
  folding: boolean,
  dockRight: boolean,
  restoreMap: () => void,
) {
  const [bounds, setBounds] = useState<Bounds | null>(null);
  const revealed = useRef(false);
  useInventoryOpacity('EquipmentMenu', revealed);
  useLayoutEffect(() => {
    let stopped = false;
    let timer: ReturnType<typeof setTimeout>;
    async function measure() {
      const map = await screenMapBounds();
      if (stopped) return;
      const next = map
        ? drawerBounds(map.size, map.view, columns, rows, map.pos, dockRight, map.statusTop)
        : null;
      setBounds((prev) =>
        prev?.left === next?.left &&
        prev?.bottom === next?.bottom &&
        prev?.width === next?.width &&
        prev?.height === next?.height
          ? prev
          : next,
      );
      timer = setTimeout(measure, 250);
    }
    measure();
    return () => {
      stopped = true;
      clearTimeout(timer);
    };
  }, [columns, rows, dockRight]);

  useLayoutEffect(() => {
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (folding) {
      const start = performance.now();
      let timer: ReturnType<typeof setTimeout>;
      function closeDrawer() {
        const remaining = 1 - (performance.now() - start) / 180;
        const height = Math.round((bounds?.height ?? 0) * remaining ** 3);
        if (bounds && height > 0 && revealed.current && !reduced) {
          Byond.winset(Byond.windowId, {
            pos: `${bounds.left},${bounds.bottom - height}`,
            size: `${bounds.width}x${height}`,
          });
          timer = setTimeout(closeDrawer, 16);
          return;
        }
        Byond.winset(Byond.windowId, { 'is-visible': false });
        focusMap();
        // Release the UI and its data, but keep the pooled browser ready.
        suspendStart();
      }
      closeDrawer();
      return () => clearTimeout(timer);
    }
    if (!bounds) {
      revealed.current = false;
      Byond.winset(Byond.windowId, { 'is-visible': false, alpha: 0 });
      return;
    }

    // Native resizes can expose an unpainted browser surface. Allocate the
    // entire drawer once, then reveal the painted surface without resizing.
    const geometry = {
      pos: `${bounds.left},${bounds.bottom - bounds.height}`,
      size: `${bounds.width}x${bounds.height}`,
    };
    if (revealed.current) {
      Byond.winset(Byond.windowId, geometry);
      return;
    }
    // At zero alpha DreamSeeker can throttle the first paint. One step above
    // transparent keeps the browser drawing without exposing its white surface.
    Byond.winset(Byond.windowId, { ...geometry, alpha: 1, 'is-visible': true });
    restoreMap();

    let frame = 0;
    let timer: ReturnType<typeof setTimeout>;
    const reveal = () => {
      cancelAnimationFrame(frame);
      clearTimeout(timer);
      const start = performance.now();
      function fade() {
        const progress = reduced || drawerPainted ? 1 : Math.min(1, (performance.now() - start) / 60);
        const eased = 1 - (1 - progress) ** 2;
        Byond.winset(Byond.windowId, { alpha: Math.max(1, Math.round(windowAlpha() * eased)) });
        if (progress < 1) {
          timer = setTimeout(fade, 15);
        } else {
          drawerPainted = true;
          revealed.current = true;
          Byond.sendMessage('visible');
        }
      }
      fade();
    };
    const deadline = performance.now() + 500;
    const waitForPaint = () => {
      const panel = document.querySelector('.EquipmentMenu');
      const styled = panel && getComputedStyle(panel).getPropertyValue('--inventory-fill');
      if ((!styled || (panel?.clientHeight ?? 0) <= 1) && performance.now() < deadline) {
        timer = setTimeout(waitForPaint, 16);
        return;
      }
      // Give the styled layout one paint, even if frame callbacks are throttled.
      frame = requestAnimationFrame(() => {
        frame = requestAnimationFrame(reveal);
      });
      timer = setTimeout(reveal, drawerPainted ? 16 : 40);
    };
    waitForPaint();
    return () => {
      cancelAnimationFrame(frame);
      clearTimeout(timer);
    };
  }, [bounds, folding, restoreMap]);
}
