import { type ReactNode, useLayoutEffect, useRef } from 'react';
import { Box, Button, ByondUi, Flex, Icon, Stack } from 'tgui-core/components';
import { useBackend } from '../../backend';
import { GetUserByAddress } from './helpers';
import { CommunicatorTab } from './types';
import type { CommunicatorData } from './types';

export const CommunicatorCallTab = () => {
  const { act, data } = useBackend<CommunicatorData>();
  const { activeCall, callRequests, userComm } = data;
  const videoContainer = useRef<HTMLDivElement>(null);
  const hasRequestBanner = data.featureRequests.length > 0;

  // ByondUi measures on mount and window resize only. The request banner
  // moves the feed without resizing the window or changing the map ID.
  useLayoutEffect(() => {
    if (!data.videoMap || !videoContainer.current) {
      return;
    }
    const { left, top } = videoContainer.current.getBoundingClientRect();
    const scale = window.devicePixelRatio ?? 1;
    Byond.winset(data.videoMap, {
      pos: `${left * scale},${top * scale}`,
    });
  }, [data.videoMap, hasRequestBanner]);

  const incomingCall = !!callRequests.incoming.length;
  const outgoingCall = !!callRequests.outgoing.length;

  // If either `userComm` is connecting to the call target,
  // or the call target is connecting to `userComm`.
  const connecting =
    userComm.connectingToAddr === callRequests.incoming[0] ||
    GetUserByAddress(data, callRequests.outgoing[0])?.connectingToAddr ===
      userComm.address;

  // Currently in an active call.
  if (activeCall) {
    return (
      <CallScreen
        name={activeCall.connectedComms
          .filter((addr) => addr !== userComm.address)
          .map((addr) => GetUserByAddress(data, addr)?.username)
          .join(', ')}
        subtitle={activeCall.duration}
        video={!!data.videoMap}
        centerItem={
          <>
            {data.videoMap && (
              <div ref={videoContainer} className="comm-video-feed">
                <ByondUi
                  key={data.videoMap}
                  width="100%"
                  height="100%"
                  params={{
                    id: data.videoMap,
                    type: 'map',
                    'is-disabled': true,
                    border: 'none',
                    letterbox: false,
                  }}
                />
              </div>
            )}
            <OptionButtons />
          </>
        }
        buttons={
          <Button
            icon="phone-slash"
            color="red"
            fontSize={2.5}
            disabled={data.observer}
            onClick={() => act('end_call')}
          >
            End Call
          </Button>
        }
      />
    );
  }

  if (outgoingCall) {
    return (
      <CallScreen
        name={GetUserByAddress(data, callRequests.outgoing[0])?.username}
        subtitle="Calling..."
        centerItem={connecting && <ConnectingSpinner />}
        buttons={
          <Button
            icon="phone-slash"
            color="red"
            fontSize={2.5}
            disabled={data.observer}
            onClick={() =>
              act('call_request', {
                action: 'cancel',
                target_address: callRequests.outgoing[0],
              })
            }
          >
            Cancel
          </Button>
        }
      />
    );
  }

  if (incomingCall) {
    return (
      <CallScreen
        name={GetUserByAddress(data, callRequests.incoming[0])?.username}
        subtitle="Incoming call"
        centerItem={connecting && <ConnectingSpinner />}
        buttons={
          <Stack justify="space-evenly">
            <Stack.Item grow>
              <Button
                fluid
                icon="phone-volume"
                color="green"
                fontSize={2}
                disabled={data.observer}
                onClick={() =>
                  act('call_request', {
                    action: 'accept',
                    target_address: callRequests.incoming[0],
                  })
                }
              >
                Accept
              </Button>
            </Stack.Item>
            <Stack.Item grow>
              <Button
                fluid
                icon="phone-slash"
                color="red"
                fontSize={2}
                disabled={data.observer}
                onClick={() =>
                  act('call_request', {
                    action: 'decline',
                    target_address: callRequests.incoming[0],
                  })
                }
              >
                Decline
              </Button>
            </Stack.Item>
          </Stack>
        }
      />
    );
  }

  return (
    <>
      <Box>Error: Something went very wrong :(</Box>
      <Box>please file a bug report</Box>
    </>
  );
};

const CallScreen = (
  props: {
    name?: string;
    subtitle: string;
    video?: boolean;
    centerItem?: ReactNode;
    buttons: ReactNode;
  },
) => {
  const { name, subtitle, centerItem, buttons } = props;

  return (
    <Flex
      className={
        props.video
          ? 'comm-call-screen comm-call-screen--video'
          : 'comm-call-screen'
      }
      direction="column"
      justify={props.video ? 'space-evenly' : 'space-between'}
      height="100%"
    >
      <Flex.Item>
        <Box className="caller-name">{name ?? '[UNKNOWN]'}</Box>
        <Box fontSize={1.5}>{subtitle}</Box>
      </Flex.Item>
      <Flex.Item className="comm-call-center">{centerItem}</Flex.Item>
      <Flex.Item>{buttons}</Flex.Item>
    </Flex>
  );
};

const OptionButtons = () => {
  const { act, data } = useBackend<CommunicatorData>();
  const {
    speakerphoneOn,
    microphoneOn,
    videoOn,
    hologramOn,
    canVideo,
    canHologram,
    videoPending,
    hologramPending,
  } = data.callSettings;

  // TODO: Improve styling. These look pretty bad at the moment.
  return (
    <Flex className="option-buttons">
      <Flex.Item>
        <Button
          disabled={data.observer}
          selected={!microphoneOn}
          onClick={() => act('toggle_mute')}
        >
          <Icon
            name={microphoneOn ? 'microphone' : 'microphone-slash'}
            color={!microphoneOn && 'red'}
          />
        </Button>
        <Box>Mute</Box>
      </Flex.Item>
      <Flex.Item>
        <Button
          onClick={() => act('switch_tab', { new_tab: CommunicatorTab.Phone })}
        >
          <Icon name="hashtag" />
        </Button>
        <Box>Keypad</Box>
      </Flex.Item>
      <Flex.Item>
        <Button
          disabled={data.observer}
          selected={speakerphoneOn}
          onClick={() => act('toggle_speakerphone')}
        >
          <Icon
            name={speakerphoneOn ? 'volume-high' : 'volume-xmark'}
            color={!speakerphoneOn && 'red'}
          />
        </Button>
        <Box>Speaker</Box>
      </Flex.Item>
      <Flex.Item>
        <Button
          onClick={() =>
            act('switch_tab', { new_tab: CommunicatorTab.Contacts })
          }
        >
          <Icon name="user-plus" />
        </Button>
        <Box>Add To Call</Box>
      </Flex.Item>
      <Flex.Item>
        <Button
          disabled={!canVideo || data.observer || videoPending}
          selected={videoOn || videoPending}
          onClick={() => act('toggle_video')}
        >
          <Icon name={videoPending ? 'spinner' : videoOn ? 'video' : 'video-slash'} spin={videoPending} />
        </Button>
        <Box>{videoPending ? 'Video Pending' : 'Video'}</Box>
      </Flex.Item>
      <Flex.Item>
        <Button
          disabled={!canHologram || data.observer || (hologramPending && !hologramOn)}
          selected={hologramOn || hologramPending}
          onClick={() => act('toggle_hologram')}
        >
          <Icon name={hologramPending ? 'spinner' : 'person-rays'} spin={hologramPending} />
        </Button>
        <Box>{hologramPending ? 'Hologram Pending' : 'Hologram'}</Box>
      </Flex.Item>
    </Flex>
  );
};

const ConnectingSpinner = () => {
  const { data } = useBackend<CommunicatorData>();
  const { callRequests, userComm } = data;

  const connectingAddress =
    userComm.connectingToAddr || callRequests.outgoing[0];

  return (
    <Flex direction="column" justify="space-around">
      <Flex.Item mb={5} fontSize={1.5}>
        <Box>Connecting to</Box>
        <Box>{connectingAddress}</Box>
      </Flex.Item>
      <Flex.Item>
        <Icon name="spinner" spin size={8} />
      </Flex.Item>
    </Flex>
  );
};
