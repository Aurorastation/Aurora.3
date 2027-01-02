import './styles/main.scss';

import { useEffect, useRef, useState } from 'react';
import { dragStartHandler } from 'tgui/drag';
import { isEscape, KEY } from 'tgui-core/keys';
import { type BooleanLike, classes } from 'tgui-core/react';

import { type Channel, ChannelIterator } from './ChannelIterator';
import { ChatHistory } from './ChatHistory';
import { LineLength, RADIO_PREFIXES, WindowSize } from './constants';
import { getPrefix, windowClose, windowOpen, windowSet } from './helpers';
import { byondMessages } from './timers';

type ByondOpen = {
  channel: Channel;
};

type ByondProps = {
  maxLength: number;
  lightMode: BooleanLike;
  scale: BooleanLike;
};

type ByondContext = {
  holopadMode: BooleanLike;
};

export function TguiSay() {
  const innerRef = useRef<HTMLTextAreaElement>(null);
  const channelIterator = useRef(new ChannelIterator());
  const chatHistory = useRef(new ChatHistory());
  const adminChatHistory = useRef(new ChatHistory());
  const messages = useRef(byondMessages);
  const scale = useRef(true);
  const currentPrefix = useRef<keyof typeof RADIO_PREFIXES | null>(null);

  // I initially wanted to make these an object or a reducer, but it's not really worth it.
  // You lose the granulatity and add a lot of boilerplate.
  const [buttonContent, setButtonContent] = useState('');
  const [holopadMode, setHolopadMode] = useState(false);
  const [lightMode, setLightMode] = useState(false);
  const [maxLength, setMaxLength] = useState(1024);
  const [size, setSize] = useState(WindowSize.Small);
  const [value, setValue] = useState('');

  const position = useRef([window.screenX, window.screenY]);
  const isDragging = useRef(false);

  function getChatHistory(): ChatHistory {
    return channelIterator.current.current() === 'Admin'
      ? adminChatHistory.current
      : chatHistory.current;
  }

  function setCurrentPrefix(prefix: keyof typeof RADIO_PREFIXES | null): void {
    currentPrefix.current = prefix;
  }

  function getPrefixLabel(prefix: keyof typeof RADIO_PREFIXES): string {
    if (holopadMode && prefix === ':h ') {
      return 'Holo';
    }
    return RADIO_PREFIXES[prefix];
  }

  function handleArrowKeys(direction: KEY.Up | KEY.Down): void {
    const chat = getChatHistory();
    const iterator = channelIterator.current;

    if (direction === KEY.Up) {
      if (chat.isAtLatest() && value) {
        // Save current message to temp history if at the most recent message
        chat.saveTemp(value);
      }
      // Try to get the previous message, fall back to the current value if none
      const prevMessage = chat.getOlderMessage();

      if (prevMessage) {
        setButtonContent(chat.getIndex().toString());
        setValue(prevMessage);
      }
    } else {
      const nextMessage = chat.getNewerMessage() || chat.getTemp() || '';

      const newContent = chat.isAtLatest()
        ? iterator.current()
        : chat.getIndex().toString();

      setButtonContent(newContent);
      setValue(nextMessage);
    }
  }

  function handleBackspaceDelete(): void {
    const chat = getChatHistory();
    const iterator = channelIterator.current;

    // User is on a chat history message
    if (!chat.isAtLatest()) {
      chat.reset();
      setButtonContent(
        currentPrefix.current
          ? getPrefixLabel(currentPrefix.current)
          : iterator.current(),
      );

      // Empty input, resets the channel
    } else if (
      currentPrefix.current &&
      iterator.isSay() &&
      value?.length === 0
    ) {
      setCurrentPrefix(null);
      setButtonContent(iterator.current());
    }
  }

  function handleButtonClick(event: React.MouseEvent<HTMLButtonElement>): void {
    isDragging.current = true;

    setTimeout(() => {
      // So the button doesn't jump around accidentally
      if (isDragging.current) {
        dragStartHandler(event.nativeEvent);
      }
    }, 50);
  }

  // Prevents the button from changing channels if it's dragged
  function handleButtonRelease(): void {
    isDragging.current = false;
    const currentPosition = [window.screenX, window.screenY];

    if (JSON.stringify(position.current) !== JSON.stringify(currentPosition)) {
      position.current = currentPosition;
      return;
    }

    handleIncrementChannel();
  }

  function handleClose(): void {
    const chat = getChatHistory();
    innerRef.current?.blur();
    windowClose(scale.current);

    setTimeout(() => {
      chat.reset();
      channelIterator.current.reset();
      unloadChat();
    }, 25);
  }

  function handleEnter(): void {
    const iterator = channelIterator.current;
    const prefix = currentPrefix.current ?? '';

    if (value?.length && value.length < maxLength) {
      getChatHistory().add(value);
      Byond.sendMessage('entry', {
        channel: iterator.current(),
        entry: iterator.isSay() ? prefix + value : value,
      });
    }

    handleClose();
  }

  function handleForceSay(): void {
    const iterator = channelIterator.current;
    const currentValue = innerRef.current?.value;

    // Only force say if we're on a visible channel and have typed something
    if (!currentValue || !iterator.isVisible()) return;

    const prefix = currentPrefix.current ?? '';
    const grunt = iterator.isSay() ? prefix + currentValue : currentValue;

    messages.current.forceSayMsg(grunt, iterator.current());
    handleClose();
  }

  function handleSaveText(): void {
    const iterator = channelIterator.current;
    const currentValue = innerRef.current?.value;

    if (!currentValue || !iterator.isVisible()) return;

    messages.current.saveText(currentValue, iterator.current());
  }

  function handleIncrementChannel(): void {
    const iterator = channelIterator.current;

    iterator.next();
    setButtonContent(iterator.current());
    setCurrentPrefix(null);
    messages.current.channelIncrementMsg(iterator.isVisible());
  }

  function handleInput(event: React.FormEvent<HTMLTextAreaElement>): void {
    const iterator = channelIterator.current;
    let newValue = event.currentTarget.value;

    const newPrefix =
      iterator.current() !== 'Admin' &&
      (getPrefix(newValue) || currentPrefix.current);
    // Handles switching prefixes
    if (newPrefix && newPrefix !== currentPrefix.current) {
      setButtonContent(getPrefixLabel(newPrefix));
      setCurrentPrefix(newPrefix);
      newValue = newValue.slice(3);
      iterator.set('Say');
    }

    // Handles typing indicators
    if (channelIterator.current.isVisible()) {
      messages.current.typingMsg();
      messages.current.saveText(newValue, iterator.current());
    }

    setValue(newValue);
  }

  function handleKeyDown(
    event: React.KeyboardEvent<HTMLTextAreaElement>,
  ): void {
    if (event.getModifierState('AltGraph')) return;

    switch (event.key) {
      case KEY.Up:
      case KEY.Down:
        event.preventDefault();
        handleArrowKeys(event.key);
        break;

      case KEY.Delete:
      case KEY.Backspace:
        handleBackspaceDelete();
        break;

      case KEY.Enter:
        event.preventDefault();
        handleEnter();
        break;

      case KEY.Tab:
        event.preventDefault();
        handleIncrementChannel();
        break;

      default:
        if (isEscape(event.key)) {
          handleClose();
        }
    }
  }

  function handleOpen(data: ByondOpen): void {
    if (
      (channelIterator.current.current() === 'Admin') !==
      (data.channel === 'Admin')
    ) {
      chatHistory.current.reset();
      adminChatHistory.current.reset();
      setValue('');
    }
    channelIterator.current.set(data.channel);

    setCurrentPrefix(null);
    setButtonContent(channelIterator.current.current());

    windowOpen(channelIterator.current.current(), scale.current);

    innerRef.current?.focus();
  }

  function handleProps(data: ByondProps): void {
    setMaxLength(data.maxLength);
    setLightMode(!!data.lightMode);
    scale.current = !!data.scale;
  }

  function handleContext(data: ByondContext): void {
    const isHolopadMode = !!data.holopadMode;
    setHolopadMode(isHolopadMode);
    if (currentPrefix.current === ':h ') {
      setButtonContent(isHolopadMode ? 'Holo' : RADIO_PREFIXES[':h ']);
    }
  }

  function unloadChat(): void {
    setCurrentPrefix(null);
    setButtonContent(channelIterator.current.current());
    setValue('');
  }

  /** Subscribe to Byond messages */
  useEffect(() => {
    Byond.subscribeTo('props', handleProps);
    Byond.subscribeTo('context', handleContext);
    Byond.subscribeTo('force', handleForceSay);
    Byond.subscribeTo('open', handleOpen);
    Byond.subscribeTo('save', handleSaveText);
    Byond.subscribeTo('close', handleClose);
  }, []);

  /** Value has changed, we need to check if the size of the window is ok */
  useEffect(() => {
    const len = value?.length || 0;

    let newSize: WindowSize;
    if (len > LineLength.Medium) {
      newSize = WindowSize.Large;
    } else if (len <= LineLength.Medium && len > LineLength.Small) {
      newSize = WindowSize.Medium;
    } else {
      newSize = WindowSize.Small;
    }

    if (size !== newSize) {
      windowSet(newSize, scale.current);
      setSize(newSize);
    }
  }, [value]);

  const prefixTheme =
    holopadMode && currentPrefix.current === ':h '
      ? 'Say'
      : currentPrefix.current && RADIO_PREFIXES[currentPrefix.current];
  const theme =
    (lightMode && 'lightMode') ||
    prefixTheme ||
    channelIterator.current.current();

  return (
    <>
      <div
        className={`window window-${theme} window-${size}`}
        onMouseDown={dragStartHandler}
      >
        {!lightMode && <div className={`shine shine-${theme}`} />}
      </div>
      <div
        className={classes(['content', lightMode && 'content-lightMode'])}
        style={{
          zoom: scale.current ? '' : `${100 / window.devicePixelRatio}%`,
        }}
      >
        <button
          className={`button button-${theme}`}
          onMouseDown={handleButtonClick}
          onMouseUp={handleButtonRelease}
          type="button"
        >
          {buttonContent}
        </button>
        <textarea
          autoCorrect="off"
          className={classes([
            'textarea',
            `textarea-${theme}`,
            value.length > LineLength.Large && 'textarea-large',
          ])}
          maxLength={maxLength}
          onInput={handleInput}
          onKeyDown={handleKeyDown}
          ref={innerRef}
          spellCheck={true}
          value={value}
        />
      </div>
    </>
  );
}
