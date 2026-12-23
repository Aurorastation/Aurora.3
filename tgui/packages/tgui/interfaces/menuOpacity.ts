import { storage } from 'common/storage';
import { type RefObject, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { windowAlpha } from '../layouts/Layout';

export type Menu = 'EquipmentMenu' | 'ItemStorage';

export function useMenuOpacity(menu: Menu) {
  const [opacity, setOpacity] = useState(80);
  const edited = useRef(false);
  const key = 'inventory-opacity-' + menu;
  useEffect(() => {
    let mounted = true;
    void storage.get(key).then((value) => {
      if (mounted && !edited.current && Number.isInteger(value) && value >= 20 && value <= 100) {
        setOpacity(value);
      }
    }).catch(() => {});
    return () => { mounted = false; };
  }, [key]);

  function save(value: number) {
    edited.current = true;
    setOpacity(value);
    void storage.set(key, value).catch(() => {});
  }

  return [opacity, save] as const;
}

// A pooled window may switch between storage, equipment and unrelated UIs.
export function useInventoryOpacity(menu: Menu, revealed?: RefObject<boolean>) {
  const [opacity] = useMenuOpacity(menu);
  useLayoutEffect(() => {
    const root = document.documentElement;
    root.style.setProperty('--window-opacity', String(opacity / 100));
    // The drawer handles its own first paint and fade-in.
    if (!revealed || revealed.current) {
      Byond.winset(Byond.windowId, { alpha: windowAlpha() });
    }
    return () => { root.style.removeProperty('--window-opacity'); };
  }, [opacity, revealed]);
}
