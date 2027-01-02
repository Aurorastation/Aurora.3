import { afterEach, beforeEach, describe, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { OutfitPicker } from '../interfaces/OutfitPicker';

const data = {
  target: 'Test crewmember',
  species: 'Human',
  current: { front: 'before', back: 'before-back' },
  outfits: [
    { name: 'Ship Engineer', category: 'Crew · Engineering' },
    { name: 'Engineer Specialist', category: 'Response teams' },
    { name: 'Raider', category: 'Antagonists' },
  ],
  revision: 3,
  preview: {
    name: 'Ship Engineer',
    views: { front: 'after', back: 'after-back' },
    role: null,
    gear: [
      { slot: 'Head', name: 'hard hat' },
      { slot: 'Belt', name: 'wrench', count: 2 },
    ],
  },
};

describe('OutfitPicker', () => {
  const sendAct = spyOn(actions, 'sendAct');

  beforeEach(() => {
    sendAct.mockClear();
    store.set(gameDataAtom, data);
  });

  afterEach(() => {
    cleanup();
    resetStore();
  });

  it('filters locally and only requests a preview on selection', () => {
    store.set(gameDataAtom, { ...data, preview: null });
    render(<OutfitPicker />);
    fireEvent.click(screen.getByText('Apply outfit'));
    fireEvent.input(
      screen.getByPlaceholderText('Search outfits and categories'),
      {
        target: { value: 'ENGINEER' },
      },
    );
    expect(screen.queryByText('Raider')).toBeNull();
    fireEvent.click(screen.getByText('Response teams'));
    expect(screen.queryByText('Ship Engineer')).toBeNull();
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Engineer Specialist'));
    expect(sendAct).toHaveBeenCalledWith('select', {
      name: 'Engineer Specialist',
    });
  });

  it('compares both views and lists packed quantities without rerolling', () => {
    render(<OutfitPicker />);
    fireEvent.click(screen.getByText('Back'));
    expect(
      screen.getByAltText('Current outfit, back').getAttribute('src'),
    ).toBe('data:image/png;base64,before-back');
    expect(screen.getByAltText('Ship Engineer, back').getAttribute('src')).toBe(
      'data:image/png;base64,after-back',
    );
    expect(screen.getByText('hard hat')).toBeTruthy();
    expect(screen.getByText('wrench')).toBeTruthy();
    expect(screen.getByText('× 2')).toBeTruthy();
    expect(sendAct).not.toHaveBeenCalled();
  });

  it('requires confirmation for the visible selection and revision', () => {
    render(<OutfitPicker />);
    fireEvent.click(screen.getByText('Apply outfit'));
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Replace gear?'));
    expect(sendAct).toHaveBeenCalledWith('apply', {
      name: 'Ship Engineer',
      revision: 3,
    });
  });

  it('cannot apply a filtered-out outfit and can cancel', () => {
    render(<OutfitPicker />);
    fireEvent.click(screen.getByText('Antagonists'));
    fireEvent.click(screen.getByText('Apply outfit'));
    expect(screen.queryByText('Replace gear?')).toBeNull();
    fireEvent.click(screen.getByText('Cancel'));
    expect(sendAct).toHaveBeenCalledTimes(1);
    expect(sendAct).toHaveBeenCalledWith('cancel');
  });
});
