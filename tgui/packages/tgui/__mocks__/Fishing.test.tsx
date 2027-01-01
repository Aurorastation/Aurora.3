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

  it('shows the server countdown, catch rating and progress', () => {
    const view = render(<Fishing />);
    const meter = screen.getByRole('progressbar', { name: 'Catch progress' });
    expect(meter.getAttribute('aria-valuenow')).toBe('42');
    expect(screen.getByText('42%')).toBeTruthy();
    expect(screen.getByText('20s')).toBeTruthy();
    expect(screen.getByText('Clean catch')).toBeTruthy();

    store.set(gameDataAtom, {
      ...fight,
      quality: 0.8,
      progress: 9,
      seconds: 5,
    });
    view.rerender(<Fishing />);
    expect(meter.getAttribute('aria-valuenow')).toBe('9');
    expect(screen.getByText('Poor catch')).toBeTruthy();
    expect(screen.getByText('5s').getAttribute('data-urgent')).toBe('true');
    expect(sendAct).toHaveBeenCalledTimes(1);
  });

  it('reels only while held and releases on lost focus', () => {
    const view = render(<Fishing />);
    const left = screen.getByText('Hold left');
    expect(screen.getByText('Sink')).toBeTruthy();
    expect(screen.queryByText('Hold right')).toBeNull();
    expect(sendAct).toHaveBeenCalledWith('ready');
    fireEvent.mouseDown(document, { button: 2 });
    expect(sendAct).toHaveBeenCalledTimes(1);
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 1 });
    expect(left.getAttribute('data-held')).toBe('true');
    fireEvent.blur(window);
    expect(left.getAttribute('data-held')).toBe('false');
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 0 });
    view.unmount();
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenCalledTimes(3);
  });

  it('supports downward input with a minnow lure', () => {
    store.set(gameDataAtom, { ...fight, bidirectional: true });
    render(<Fishing />);
    const right = screen.getByText('Hold right');
    expect(screen.getByText('Hover')).toBeTruthy();
    expect(screen.queryByText('Sink')).toBeNull();
    fireEvent.mouseDown(document, { button: 2 });
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: -1 });
    expect(right.getAttribute('data-held')).toBe('true');
    fireEvent.mouseUp(document);
    expect(right.getAttribute('data-held')).toBe('false');
    expect(sendAct).toHaveBeenLastCalledWith('reel', { direction: 0 });
  });

  it('leaves automatic reeling and the outcome to the server', () => {
    store.set(gameDataAtom, { ...fight, auto_reel: true, progress: 100 });
    render(<Fishing />);
    expect(screen.getByText('Auto reel')).toBeTruthy();
    expect(screen.queryByText('Hold left')).toBeNull();
    expect(screen.getByText('100%')).toBeTruthy();
    fireEvent.mouseDown(document, { button: 0 });
    expect(sendAct).toHaveBeenCalledTimes(1);
    expect(sendAct).toHaveBeenCalledWith('ready');
  });
});
