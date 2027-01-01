import { expect, it, spyOn } from 'bun:test';
import { cleanup, render } from '@testing-library/react';
import { gameDataAtom, resetStore, store } from '../../events/store';
import { CommunicatorCallTab } from './CommunicatorCallTab';

it('repositions the native video map when a request banner changes the layout', () => {
  const winset = spyOn(Byond, 'winset');
  const data = {
    userComm: { address: 'local' },
    allUsers: [{ address: 'remote', username: 'Remote' }],
    callRequests: { incoming: [], outgoing: [] },
    activeCall: { connectedComms: ['local', 'remote'], duration: '00:01' },
    callSettings: { videoOn: true, canVideo: true, canHologram: true },
    videoMap: 'testmap',
    featureRequests: [{ feature: 'hologram', address: 'remote' }],
  };
  let top = 201;
  const bounds = spyOn(
    HTMLElement.prototype,
    'getBoundingClientRect',
  ).mockImplementation(() => new DOMRect(117, top, 240, 240));
  try {
    store.set(gameDataAtom, data);
    const { rerender } = render(<CommunicatorCallTab />);
    expect(winset).toHaveBeenCalledWith(
      'testmap',
      expect.objectContaining({ pos: '117,201' }),
    );
    top = 146;
    store.set(gameDataAtom, { ...data, featureRequests: [] });
    rerender(<CommunicatorCallTab />);
    expect(winset).toHaveBeenLastCalledWith('testmap', { pos: '117,146' });
    top = 201;
    store.set(gameDataAtom, data);
    rerender(<CommunicatorCallTab />);
    expect(winset).toHaveBeenLastCalledWith('testmap', { pos: '117,201' });
  } finally {
    cleanup();
    bounds.mockRestore();
    winset.mockRestore();
    resetStore();
  }
});
