import { expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';
import * as actions from '../../events/act';
import { gameDataAtom, resetStore, store } from '../../events/store';
import { CommunicatorMessagesTab } from './CommunicatorMessagesTab';

it('keeps history readable and restores the composer when NTNet returns', () => {
  const address = 'fc00:1234:5678:90ab';
  const data = {
    userComm: { address: 'local' },
    allUsers: [],
    selectedChatAddress: address,
    activeChats: [
      {
        chatTarget: address,
        targetName: 'Engineering',
        messages: [{ content: 'Saved text', timeSent: '02:24' }],
      },
    ],
  };
  try {
    store.set(gameDataAtom, { ...data, offline: true });
    const { getByText, getByPlaceholderText, rerender } = render(
      <CommunicatorMessagesTab />,
    );
    expect(getByText('Saved text')).toBeTruthy();
    expect(getByPlaceholderText('NTNet offline').hasAttribute('disabled')).toBe(
      true,
    );
    store.set(gameDataAtom, {
      ...data,
      offline: false,
      allUsers: [{ address, username: 'Engineering' }],
    });
    rerender(<CommunicatorMessagesTab />);
    const composer = getByPlaceholderText('Type a message and press Enter');
    expect(composer.hasAttribute('disabled')).toBe(false);
    expect(getByText('Saved text')).toBeTruthy();
  } finally {
    cleanup();
    resetStore();
  }
});

it('keeps the landline address separate from the timestamp and opens the chat', () => {
  const sendAct = spyOn(actions, 'sendAct');
  const address = 'fc00:1234:5678:90ab';
  const name = 'Engineering Department Landline';
  const preview = 'Test'.repeat(128);
  try {
    store.set(gameDataAtom, {
      allUsers: [],
      activeChats: [
        {
          chatTarget: address,
          targetName: name,
          messages: [{ content: preview, timeSent: '02:24' }],
        },
      ],
    });
    const { getByText } = render(<CommunicatorMessagesTab />);
    const heading = getByText(name).parentElement;
    expect(heading?.contains(getByText('02:24'))).toBe(true);
    expect(heading?.contains(getByText(address))).toBe(false);
    expect(getByText(address).style.position).not.toBe('absolute');
    fireEvent.click(getByText(preview));
    expect(sendAct).toHaveBeenCalledWith('select_chat', {
      target_address: address,
    });
  } finally {
    cleanup();
    sendAct.mockRestore();
    resetStore();
  }
});
