import { expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';
import * as actions from '../../events/act';
import { gameDataAtom, resetStore, store } from '../../events/store';
import { CommunicatorPhoneTab } from './CommunicatorPhoneTab';

it('blocks dialing and new chats offline without clearing the dialed number', () => {
  const sendAct = spyOn(actions, 'sendAct');
  sendAct.mockClear();
  const data = {
    allUsers: [],
    friendsList: { active: [], missing: [] },
  };
  try {
    store.set(gameDataAtom, { ...data, offline: true });
    const { getByText, rerender } = render(<CommunicatorPhoneTab />);
    for (const digit of 'FC00CALLHOMEZ9Z9') {
      fireEvent.click(getByText(digit));
      rerender(<CommunicatorPhoneTab />);
    }
    fireEvent.click(getByText('Call'));
    fireEvent.click(getByText('Message'));
    expect(sendAct).not.toHaveBeenCalled();
    store.set(gameDataAtom, { ...data, offline: false });
    rerender(<CommunicatorPhoneTab />);
    fireEvent.click(getByText('Call'));
    expect(sendAct).toHaveBeenCalledWith('call_request', {
      action: 'send',
      target_address: 'fc00:call:home:z9z9',
    });
  } finally {
    cleanup();
    sendAct.mockRestore();
    resetStore();
  }
});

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
