import { expect, it } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';
import { gameDataAtom, resetStore, store } from '../../events/store';
import { CommunicatorPhoneTab } from './CommunicatorPhoneTab';

it('dials an alphanumeric address using only the keypad', () => {
  try {
    store.set(gameDataAtom, {
      allUsers: [],
      friendsList: { active: [], missing: [] },
    });
    const { container, getByText, getByDisplayValue, rerender } = render(
      <CommunicatorPhoneTab />,
    );
    const keys = container.querySelectorAll('.comm-keypad .Button');
    expect(Array.from(keys, (key) => key.textContent).join('')).toBe(
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    );
    for (const character of 'FC00CALLHOMEZ9Z9') {
      fireEvent.click(getByText(character));
      rerender(<CommunicatorPhoneTab />);
    }
    expect(getByDisplayValue('fc00:call:home:z9z9')).toBeTruthy();
  } finally {
    cleanup();
    resetStore();
  }
});
