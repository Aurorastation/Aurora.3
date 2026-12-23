import { useState } from 'react';
import {
  Button,
  ByondUi,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { SearchBar } from './common/SearchBar';

type CameraData = {
  ai: BooleanLike;
  camera_map: string | null;
  current_camera: Camera | null;
  current_network: string | null;
  networks: string[];
  cameras: Camera[] | null;
};

type Camera = {
  name: string;
  deact: BooleanLike;
  camera: string;
};

export function CameraMonitoring() {
  const { act, data } = useBackend<CameraData>();
  const { ai, camera_map, current_camera, current_network, networks } = data;

  return (
    <NtosWindow height={710} width={930}>
      <NtosWindow.Content>
        <Stack fill>
          <Stack.Item basis={ai ? '100%' : '34%'}>
            <Stack vertical fill>
              <Stack.Item basis={current_network ? '30%' : '100%'}>
                <Section
                  fill
                  scrollable
                  title="Networks"
                  buttons={
                    !!ai && (
                      <Button icon="user-circle" onClick={() => act('reset')}>
                        Reset
                      </Button>
                    )
                  }
                >
                  {networks?.length ? (
                    networks.map((network) => (
                      <Button
                        key={network}
                        selected={current_network === network}
                        onClick={() =>
                          act('switch_network', { switch_network: network })
                        }
                      >
                        {network}
                      </Button>
                    ))
                  ) : (
                    <NoticeBox>No networks available.</NoticeBox>
                  )}
                </Section>
              </Stack.Item>
              {current_network && (
                <Stack.Item grow>
                  <CameraList key={current_network} />
                </Stack.Item>
              )}
            </Stack>
          </Stack.Item>
          {!ai && (
            <Stack.Item grow>
              <Section
                fill
                title={current_camera?.name || 'Camera feed'}
                buttons={
                  camera_map && (
                    <Button icon="stop" onClick={() => act('reset')}>
                      Stop feed
                    </Button>
                  )
                }
              >
                {camera_map ? (
                  <ByondUi
                    key={camera_map}
                    width="100%"
                    height="100%"
                    params={{
                      id: camera_map,
                      type: 'map',
                      'is-disabled': true,
                    }}
                  />
                ) : (
                  <NoticeBox>
                    {current_network
                      ? 'Select a camera to watch its live feed.'
                      : 'Select a network to browse its cameras.'}
                  </NoticeBox>
                )}
              </Section>
            </Stack.Item>
          )}
        </Stack>
      </NtosWindow.Content>
    </NtosWindow>
  );
}

function CameraList() {
  const { act, data } = useBackend<CameraData>();
  const [query, setQuery] = useState('');
  const cameras = data.cameras?.filter((camera) =>
    camera.name?.toLowerCase().includes(query.toLowerCase()),
  );

  return (
    <Section
      fill
      scrollable
      title="Cameras"
      buttons={
        <SearchBar
          placeholder="Search by name"
          query={query}
          onSearch={setQuery}
          style={{ width: '12em' }}
        />
      }
    >
      {cameras?.length ? (
        cameras.map((camera) => (
          <Button
            key={camera.camera}
            fluid
            textAlign="left"
            icon={camera.deact ? 'video-slash' : 'video'}
            disabled={camera.deact}
            selected={data.current_camera?.camera === camera.camera}
            style={{ whiteSpace: 'normal' }}
            onClick={() =>
              act('switch_camera', { switch_camera: camera.camera })
            }
          >
            {camera.name}
          </Button>
        ))
      ) : (
        <NoticeBox>
          {data.cameras?.length
            ? 'No matching cameras.'
            : 'No cameras detected.'}
        </NoticeBox>
      )}
    </Section>
  );
}
