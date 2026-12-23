import { afterEach, beforeEach, describe, expect, it, spyOn } from 'bun:test';
import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { CameraMonitoring } from '../interfaces/CameraMonitoring';

const camera = { name: 'Hangar', camera: 'cam-ref', deact: false };
const monitor = {
  networks: ['Expedition', 'News'],
  current_network: 'Expedition',
  cameras: [camera, { name: 'Airlock', camera: 'offline', deact: true }],
};

describe('CameraMonitoring', () => {
  const sendAct = spyOn(actions, 'sendAct');
  const winset = spyOn(Byond, 'winset');

  beforeEach(() => {
    sendAct.mockClear();
    winset.mockClear();
    store.set(gameDataAtom, monitor);
  });

  afterEach(() => {
    cleanup();
    resetStore();
  });

  it('selects networks and online cameras without opening a map locally', () => {
    render(<CameraMonitoring />);
    fireEvent.click(screen.getByText('Airlock'));
    expect(sendAct).not.toHaveBeenCalled();
    fireEvent.click(screen.getByText('Hangar'));
    expect(sendAct).toHaveBeenCalledWith('switch_camera', {
      switch_camera: camera.camera,
    });
    fireEvent.click(screen.getByText('News'));
    expect(sendAct).toHaveBeenCalledWith('switch_network', {
      switch_network: 'News',
    });
    expect(winset).not.toHaveBeenCalled();
  });

  it('mounts a read-only server map and releases it when the feed stops', () => {
    store.set(gameDataAtom, {
      ...monitor,
      current_camera: camera,
      camera_map: 'camera1map',
    });
    const { rerender } = render(<CameraMonitoring />);
    expect(winset).toHaveBeenCalledWith(
      'camera1map',
      expect.objectContaining({ type: 'map', 'is-disabled': true }),
    );
    fireEvent.click(screen.getByText('Stop feed'));
    expect(sendAct).toHaveBeenCalledWith('reset');
    store.set(gameDataAtom, monitor);
    rerender(<CameraMonitoring />);
    expect(winset).toHaveBeenCalledWith('camera1map', { parent: '' });
  });

  it('keeps AI eye controls separate from the live feed', () => {
    store.set(gameDataAtom, { ...monitor, ai: true });
    render(<CameraMonitoring />);
    fireEvent.click(screen.getByText('Reset'));
    expect(sendAct).toHaveBeenCalledWith('reset');
    expect(screen.queryByText('Camera feed')).toBeNull();
  });
});
