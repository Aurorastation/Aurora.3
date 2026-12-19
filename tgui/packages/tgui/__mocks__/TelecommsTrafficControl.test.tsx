import { afterEach, beforeEach, describe, expect, it, spyOn } from 'bun:test';
import {
  cleanup,
  fireEvent,
  render,
  screen,
  within,
} from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, resetStore, store } from '../events/store';
import { NtslScriptReference } from '../interfaces/NtslScriptReference';
import { TelecommsTrafficControl } from '../interfaces/TelecommsTrafficControl';

const commonServer = {
  ref: 'common-server',
  id: 'Common Server',
  online: true,
  enabled: false,
  source: 'signal.content = "[Relay] " + signal.content;',
  revision: 3,
  error: null,
  frequencies: [1459],
};

describe('Telecomms Traffic Control', () => {
  const sendAct = spyOn(actions, 'sendAct');

  beforeEach(() => {
    sendAct.mockClear();
  });

  afterEach(() => {
    cleanup();
    resetStore();
  });

  it('offers an explicit live toggle before the script editor', () => {
    store.set(gameDataAtom, {
      authorized: true,
      network: 'tcommsat',
      servers: [commonServer],
    });

    render(<TelecommsTrafficControl />);

    const toggle = screen.getByText('Turn script on');
    const editor = screen.getByDisplayValue(commonServer.source);
    expect(screen.getByText('Radio script is off')).toBeTruthy();
    expect(
      toggle.compareDocumentPosition(editor) & Node.DOCUMENT_POSITION_FOLLOWING,
    ).toBeTruthy();

    fireEvent.click(toggle);
    expect(sendAct).toHaveBeenLastCalledWith('set_enabled', {
      server: commonServer.ref,
      revision: commonServer.revision,
      enabled: true,
    });
  });

  it('identifies the live script and previews a formatted Common frequency', () => {
    store.set(gameDataAtom, {
      authorized: true,
      network: 'tcommsat',
      servers: [{ ...commonServer, enabled: true }],
    });

    render(<TelecommsTrafficControl />);

    expect(screen.getByText('Radio script is on')).toBeTruthy();
    expect(screen.getByText('Turn script off')).toBeTruthy();
    expect(screen.getByText('145.9 MHz')).toBeTruthy();

    fireEvent.click(screen.getByText('Preview message'));
    expect(sendAct).toHaveBeenLastCalledWith('test', {
      server: commonServer.ref,
      revision: commonServer.revision,
      source: commonServer.source,
      message: 'Radio check.',
      frequency: 1459,
    });
  });

  it('requests a separate reference window and keeps the editor interactive', () => {
    store.set(gameDataAtom, {
      authorized: true,
      network: 'tcommsat',
      servers: [commonServer],
    });
    render(<TelecommsTrafficControl />);

    fireEvent.click(screen.getByText('Script reference'));
    expect(sendAct).toHaveBeenLastCalledWith('open_reference');
    const editor = screen.getByDisplayValue(commonServer.source);
    expect(editor.closest('[inert]')).toBeNull();
  });

  it('renders the guide in its own window and offers the last example for selection', () => {
    store.set(gameDataAtom, {
      reference: {
        channels: { common: 1459, engineering: 1357 },
        languages: { basic: { name: 'Ceti Basic', assignable: true } },
      },
    });

    const { container } = render(<NtslScriptReference />);
    const guide = within(container);
    expect(guide.getByText('NTSL Script Reference')).toBeTruthy();
    expect(guide.queryByRole('dialog')).toBeNull();
    for (const field of [
      'content',
      'frequency',
      'source',
      'job',
      'language',
      'pass',
    ]) {
      expect(guide.getByText('signal.' + field)).toBeTruthy();
    }

    fireEvent.click(guide.getByText('Channels'));
    expect(guide.getByText('channels.common')).toBeTruthy();
    expect(guide.getByText('channels.engineering')).toBeTruthy();
    fireEvent.click(guide.getByText('Languages'));
    expect(guide.getByText('languages.basic')).toBeTruthy();

    fireEvent.click(guide.getByText('Examples'));
    const counter = guide.getByRole('textbox', {
      name: 'Count messages on this server',
    }) as HTMLTextAreaElement;
    const buttons = guide.getAllByText('Select code');
    fireEvent.click(buttons[buttons.length - 1]);
    expect(counter.selectionStart).toBe(0);
    expect(counter.selectionEnd).toBe(counter.value.length);
  });
});
