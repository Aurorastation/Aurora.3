import { afterEach, expect, test } from 'bun:test';
import { cleanup, render, screen } from '@testing-library/react';
import { gameDataAtom, resetStore, store } from '../events/store';
import { ShuttleControlConsoleMultiExplore } from '../interfaces/ShuttleControlConsoleMultiExplore';

afterEach(() => {
  cleanup();
  resetStore();
});

test('ignition can finish while the shuttle is waiting for a door', () => {
  store.set(gameDataAtom, {
    shuttle_state: 'warmup',
    ignition_seconds: 0,
    has_docking: true,
    docking_status: 'undocking',
    docking_progress: 'Shuttle door obstructed',
    can_cancel: true,
  });
  render(<ShuttleControlConsoleMultiExplore />);
  screen.getByText('Ready');
  screen.getByText('Shuttle door obstructed');
  expect(screen.queryByText(/Landing in/)).toBeNull();
});

test('the flight countdown is time to landing', () => {
  store.set(gameDataAtom, { shuttle_state: 'in_transit', arrival_seconds: 12 });
  render(<ShuttleControlConsoleMultiExplore />);
  screen.getByText('Landing in 12 s');
});

test('a confirmed dock can still have closed doors', () => {
  store.set(gameDataAtom, {
    shuttle_state: 'idle',
    has_docking: true,
    docking_status: 'docked',
    docking_progress: 'Shuttle doors closed',
  });
  render(<ShuttleControlConsoleMultiExplore />);
  screen.getByText('Docked');
  screen.getByText('Shuttle doors closed');
});
