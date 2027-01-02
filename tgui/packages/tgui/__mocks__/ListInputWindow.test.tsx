import { afterEach, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { ListInputWindow } from '../interfaces/ListInputWindow';

afterEach(() => {
  cleanup();
  resetStore();
});

it('previews list entries without changing or submitting the selected entry', () => {
  const sendAct = spyOn(actions, 'sendAct');
  sendAct.mockClear();
  store.set(gameDataAtom, {
    init_value: 'Off',
    items: ['Off', 'Robot', 'Demon'],
    preview_items: ['Robot', 'Demon'],
    title: 'Speech Blip',
  });

  render(<ListInputWindow />);
  expect(screen.queryByLabelText('Preview Off')).toBeNull();

  fireEvent.click(screen.getByLabelText('Preview Robot'));
  fireEvent.keyDown(screen.getByLabelText('Preview Demon'), {
    key: 'Enter',
    keyCode: 13,
    which: 13,
  });
  expect(sendAct.mock.calls).toEqual([
    ['preview', { entry: 'Robot' }],
    ['preview', { entry: 'Demon' }],
  ]);

  fireEvent.click(screen.getByText('Submit'));
  expect(sendAct).toHaveBeenLastCalledWith('submit', { entry: 'Off' });
});
