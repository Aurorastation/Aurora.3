import { type MouseEvent as ReactMouseEvent, useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { focusMap } from '../../focus';

export type ItemAction = [label: string, run: () => void];
type Menu = { x: number; y: number; actions: ItemAction[]; divider: number };

export function useItemActions(snapshot: string, keepMapFocus = false) {
  const [menu, setMenu] = useState<Menu | null>(null);
  const popupRef = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    const node = popupRef.current;
    if (!node || !menu) return;
    const x = Math.min(menu.x, window.innerWidth - node.offsetWidth);
    const y = Math.min(menu.y, window.innerHeight - node.offsetHeight);
    node.style.left = Math.max(0, x) + 'px';
    node.style.top = Math.max(0, y) + 'px';
    node.scrollTop = 0;
  }, [menu]);
  useEffect(() => {
    setMenu(null);
  }, [snapshot]);
  useEffect(() => {
    if (!menu) return;
    const close = () => setMenu(null);
    const escape = (event: KeyboardEvent) => {
      if (event.key === 'Escape') close();
    };
    // An inventory window gives native focus back to the map even while
    // a context menu is open. Dismiss it when the pointer leaves instead.
    if (keepMapFocus) document.addEventListener('mouseleave', close);
    else window.addEventListener('blur', close);
    window.addEventListener('mousedown', close);
    window.addEventListener('keydown', escape);
    return () => {
      document.removeEventListener('mouseleave', close);
      window.removeEventListener('blur', close);
      window.removeEventListener('mousedown', close);
      window.removeEventListener('keydown', escape);
    };
  }, [menu, keepMapFocus]);

  function show(
    event: ReactMouseEvent,
    options: ItemAction[],
    commands?: string[],
    run?: (name: string) => void,
  ) {
    event.preventDefault();
    event.stopPropagation();
    const actions: ItemAction[] = [];
    if (run) {
      for (const name of new Set(['Examine', ...(commands ?? [])])) {
        if (!options.some(([label]) => label === name)) actions.push([name, () => run(name)]);
      }
    }
    const divider = actions.length;
    actions.push(...options);
    setMenu(actions.length ? { x: event.clientX, y: event.clientY, actions, divider } : null);
  }

  const popup = menu && createPortal(
    <div
      className="InventoryActions"
      ref={popupRef}
      role="menu"
      aria-label="Item actions"
      onClick={(event) => event.stopPropagation()}
      onMouseDown={(event) => event.stopPropagation()}
      onContextMenu={(event) => event.preventDefault()}
    >
      {menu.actions.map(([label, run], index) => (
        <button
          key={label + index}
          type="button"
          role="menuitem"
          data-divider={index > 0 && index === menu.divider}
          onClick={() => {
            setMenu(null);
            focusMap();
            run();
          }}
        >
          {label}
        </button>
      ))}
    </div>,
    document.body,
  );
  return { show, popup };
}

export function useInventoryActions(snapshot: string, storageWindows?: string[]) {
  const windows = useRef(storageWindows);
  windows.current = storageWindows;
  const restoreMap = useCallback(() => {
    // Raise inventories above the drawer and return input to the map in one
    // native call. Never re-show a closed window or change its geometry.
    if (windows.current?.length) {
      const props: Record<string, boolean> = {};
      for (const id of windows.current) props[id + '.focus'] = true;
      props['mapwindow.map.focus'] = true;
      Byond.winset(null, props);
    } else {
      focusMap();
    }
  }, []);
  useLayoutEffect(() => {
    // Keep the browser from focusing buttons on press. Do not cancel pointer
    // events for the title bar, scrollbar, or resize handles.
    function preventButtonFocus(event: MouseEvent) {
      if (event.target instanceof Element && event.target.closest('button, input, label')) {
        event.preventDefault();
      }
    }
    function restore() {
      if (document.activeElement instanceof HTMLElement) {
        document.activeElement.blur();
      }
      restoreMap();
    }
    window.addEventListener('mousedown', preventButtonFocus, true);
    window.addEventListener('focus', restore);
    window.addEventListener('focusin', restore);
    window.addEventListener('mouseup', restore, true);
    return () => {
      window.removeEventListener('mousedown', preventButtonFocus, true);
      window.removeEventListener('focus', restore);
      window.removeEventListener('focusin', restore);
      window.removeEventListener('mouseup', restore, true);
    };
  }, [restoreMap]);
  const actions = useItemActions(snapshot, true);
  return { ...actions, restoreMap };
}
