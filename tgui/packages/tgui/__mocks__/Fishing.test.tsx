import { afterEach, beforeEach, describe, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { Fishing } from '../interfaces/Fishing';

const fight = {
  fish: 325,
  bait: 210,
  bait_height: 320,
  progress: 42,
  quality: 1.3,
  seconds: 20,
  auto_reel: false,
  bidirectional: false,
};

describe('Fishing', () => {
  const sendAct = spyOn(actions, 'sendAct');

  beforeEach(() => {
    sendAct.mockClear();
    store.set(gameDataAtom, fight);
  });

  afterEach(() => {
    cleanup();
    resetStore();
  });

  it('positions the fish marker on the Azure Peak gauge', () => {
    store.set(gameDataAtom, { ...fight, fish: 500 });
    const view = render(<Fishing />);
    const marker = view.container.querySelector<HTMLElement>(
      '.fishing_hud32x96.fish',
    );
    expect(marker?.style.transform).toBe('translateY(-38px)');
  });

  it('reels only while held and releases on lost focus', () => {
    const view = render(<Fishing />);
    expect(screen.getByText('Clean catch')).toBeTruthy();
    expect(sendAct).toHaveBeenCalledWith('ready');
    fireEvent.mouseDown(document, { button: 2 });
    expect(sendAct).toHaveBeenCalledTimes(1);
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 1 });
    fireEvent.blur(window);
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 0 });
    view.unmount();
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenCalledTimes(3);
  });

  it('supports downward input with a minnow lure', () => {
    store.set(gameDataAtom, { ...fight, bidirectional: true });
    render(<Fishing />);
    fireEvent.mouseDown(document, { button: 2 });
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: -1 });
    fireEvent.mouseUp(document);
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 0 });
  });

  it('leaves automatic reeling and the outcome to the server', () => {
    store.set(gameDataAtom, { ...fight, auto_reel: true, progress: 100 });
    render(<Fishing />);
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenCalledTimes(1);
    expect(sendAct).toHaveBeenCalledWith('ready');
  });
});
