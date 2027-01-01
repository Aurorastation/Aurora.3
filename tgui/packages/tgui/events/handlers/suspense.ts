import { flushSync } from 'react-dom';
import { focusMap } from '../../focus';
import { logger } from '../../logging';
import { suspendRenderer } from '../../renderer';
import {
  configAtom,
  resetStore,
  store,
  suspendedAtom,
  suspendingAtom,
} from '../store';

/// --------- Handlers ------------------------------------------------------///

let suspendInterval: NodeJS.Timeout | null = null;

/** Resets all state and refocuses byond window */
export function suspend(): void {
  suspendRenderer();
  if (Byond.windowId === 'mapwindow.hud_toolbar') {
    holdSidebarFrame();
    // A same-type replacement can arrive in this tick. Unmount the old HUD
    // first so the next one sends its mounted event without hiding the dock.
    flushSync(() => store.set(suspendedAtom, Date.now()));
    resetStore();
    return;
  }
  resetStore();

  if (suspendInterval) clearInterval(suspendInterval);

  store.set(configAtom, (prev) => ({
    ...prev,
    title: '',
    status: 1,
  }));
  store.set(suspendingAtom, false);
  store.set(suspendedAtom, Date.now());

  Byond.winset(Byond.windowId, {
    'is-visible': false,
  });

  focusMap();
}

/// --------- Helpers -------------------------------------------------------///

// Keep only an inert visual copy while React unmounts the previous body's
// controls. The incoming HUD stays interactive throughout the crossfade.
function holdSidebarFrame() {
  const root = document.getElementById('react-root');
  const sidebar = root?.querySelector<HTMLElement>('.HumanToolbar');
  if (!root || !sidebar) return;

  document.getElementById('sidebar-handoff')?.remove();
  const frame = sidebar.cloneNode(true) as HTMLElement;
  frame.id = 'sidebar-handoff';
  frame.inert = true;
  frame.setAttribute('aria-hidden', 'true');
  Object.assign(frame.style, {
    position: 'fixed',
    inset: '0',
    zIndex: '1000',
    pointerEvents: 'none',
  });
  document.body.appendChild(frame);

  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const observer = new MutationObserver(() => {
    if (root.querySelector('.HumanToolbar')) fadeOut();
  });
  // A disconnected or slow replacement must not leave a stale HUD on screen.
  const timeout = setTimeout(fadeOut, 350);
  observer.observe(root, { childList: true, subtree: true });

  function fadeOut() {
    observer.disconnect();
    clearTimeout(timeout);
    if (reducedMotion || !frame.isConnected) {
      frame.remove();
      return;
    }
    const fade = frame.animate([{ opacity: 1 }, { opacity: 0 }], {
      duration: 180,
      easing: 'ease-in-out',
      fill: 'forwards',
    });
    fade.onfinish = () => frame.remove();
  }
}

const TWO_SECONDS = 2000;

function suspendMsg(): void {
  Byond.sendMessage('suspend');
}

/** Signals Byond to dismiss the window */
export function suspendStart(): void {
  if (suspendInterval) clearInterval(suspendInterval);

  store.set(suspendingAtom, true);

  logger.log(`suspending (${Byond.windowId})`);
  suspendMsg();
  suspendInterval = setInterval(suspendMsg, TWO_SECONDS);
}
