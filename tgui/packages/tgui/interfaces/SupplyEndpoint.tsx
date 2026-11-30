import {
  Button,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Receiver = {
  name: string;
  network_id: string;
  ref: string;
};

type DropZone = {
  name: string;
  site: string;
  ref: string;
};

type SupplyEndpointData = {
  pad_linked: BooleanLike;
  pad_name?: string;
  computer_operational: BooleanLike;
  pads?: Receiver[];
  endpoint_type: 'platform' | 'receiver';
  network_id: string;
  operational: BooleanLike;
  busy: BooleanLike;
  linked: BooleanLike;
  linked_id?: string;
  receivers?: Receiver[];
  drop_zones?: DropZone[];
  stored_metal?: number;
  pod_metal_cost?: number;
  pod_exists?: BooleanLike;
  pod_docked: BooleanLike;
  pod_state?: string;
  pod_eta: number;
  pod_incoming: BooleanLike;
  pod_destination?: string;
  pod_open?: BooleanLike;
  pod_personnel: BooleanLike;
  pod_capacity: number;
  pod_max_capacity: number;
};

export const SupplyEndpoint = (props) => {
  const { act, data } = useBackend<SupplyEndpointData>();
  const disabled = !data.operational || !!data.busy;

  if (!data.pad_linked) {
    return (
      <Window theme="hephaestus">
        <Window.Content scrollable>
          <Section title="Nearby Supply Pads">
            <NoticeBox>
              Link this computer to a nearby landing pad to operate it.
            </NoticeBox>
            {!data.pads?.length && (
              <NoticeBox>No unassigned pad is next to this computer.</NoticeBox>
            )}
            <Stack vertical>
              {data.pads?.map((pad) => (
                <Stack.Item key={pad.ref}>
                  <Button
                    fluid
                    content={`${pad.name} — ${pad.network_id}`}
                    disabled={!data.computer_operational}
                    icon="link"
                    onClick={() => act('link_pad', { ref: pad.ref })}
                  />
                </Stack.Item>
              ))}
            </Stack>
          </Section>
        </Window.Content>
      </Window>
    );
  }

  return (
    <Window theme="hephaestus">
      <Window.Content scrollable>
        {!data.operational && (
          <NoticeBox danger>The endpoint is not operational.</NoticeBox>
        )}
        <Section title="Connection">
          <LabeledList>
            <LabeledList.Item label="Landing pad">
              {data.pad_name}
            </LabeledList.Item>
            <LabeledList.Item label="Endpoint ID">
              {data.network_id}
            </LabeledList.Item>
            <LabeledList.Item label="Status">
              {data.busy
                ? 'Busy'
                : data.operational
                  ? 'Operational'
                  : 'Offline'}
            </LabeledList.Item>
            <LabeledList.Item label="Linked endpoint">
              {data.linked_id || 'None'}
            </LabeledList.Item>
          </LabeledList>
          <Button
            mt={1}
            content="Unlink Pad"
            disabled={disabled}
            icon="unlink"
            onClick={() => act('unlink_pad')}
          />
          {!!data.linked && (
            <Button
              mt={1}
              color="bad"
              content="Disconnect"
              disabled={disabled}
              icon="unlink"
              onClick={() => act('disconnect')}
            />
          )}
        </Section>

        {data.endpoint_type === 'platform' && !data.linked && (
          <Section title="Available Receivers">
            {!data.receivers?.length && (
              <NoticeBox>No receiver is currently in range.</NoticeBox>
            )}
            <Stack vertical>
              {data.receivers?.map((receiver) => (
                <Stack.Item key={receiver.ref}>
                  <Button
                    fluid
                    content={`${receiver.name} — ${receiver.network_id}`}
                    disabled={disabled}
                    icon="satellite-dish"
                    onClick={() => act('connect', { ref: receiver.ref })}
                  />
                </Stack.Item>
              ))}
            </Stack>
          </Section>
        )}

        {data.endpoint_type === 'receiver' && (
          <Section title="Pod Fabricator">
            <LabeledList>
              <LabeledList.Item label="Stored steel">
                {data.stored_metal}/{data.pod_metal_cost}
              </LabeledList.Item>
            </LabeledList>
            {!data.pod_exists && (
              <Stack mt={1}>
                <Stack.Item>
                  <Button
                    content="Cargo Pod"
                    disabled={
                      disabled ||
                      (data.stored_metal || 0) < (data.pod_metal_cost || 0)
                    }
                    icon="box"
                    onClick={() => act('manufacture')}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    content="Personnel Pod"
                    disabled={
                      disabled ||
                      (data.stored_metal || 0) < (data.pod_metal_cost || 0)
                    }
                    icon="users"
                    onClick={() => act('manufacture_personnel')}
                  />
                </Stack.Item>
              </Stack>
            )}
          </Section>
        )}

        {data.endpoint_type === 'receiver' && (
          <Section title="Away-site Delivery">
            <NoticeBox>
              Launch a one-way delivery to a shuttle landing zone within one
              overmap tile. The pod lands at a random clear spot and stays there.
              {data.pod_personnel
                ? ' Occupants can leave after touchdown.'
                : ' Open it to unload the cargo.'}
            </NoticeBox>
            {!data.drop_zones?.length && (
              <NoticeBox>No shuttle landing zones are in drop range.</NoticeBox>
            )}
            <Stack vertical>
              {data.drop_zones?.map((zone) => (
                <Stack.Item key={zone.ref}>
                  <Button
                    fluid
                    content={`Launch to ${zone.site} - ${zone.name}`}
                    disabled={disabled || !data.pod_docked}
                    icon="parachute-box"
                    onClick={() => act('drop', { ref: zone.ref })}
                  />
                </Stack.Item>
              ))}
            </Stack>
          </Section>
        )}

        {!!(data.pod_exists || data.pod_docked) && (
          <Section title={data.pod_personnel ? 'Personnel Pod' : 'Supply Pod'}>
            {!!data.pod_incoming && data.pod_eta > 0 && data.pod_eta <= 10 && (
              <NoticeBox danger>
                Pod landing in {data.pod_eta} seconds. Keep the center tile clear!
              </NoticeBox>
            )}
            <LabeledList>
              <LabeledList.Item label="State">
                {data.pod_state || 'Unavailable'}
              </LabeledList.Item>
              {data.pod_eta > 0 && (
                <>
                  <LabeledList.Item
                    label={data.pod_incoming ? 'Incoming pod' : 'Time to arrival'}
                  >
                    {data.pod_eta} seconds
                  </LabeledList.Item>
                  <LabeledList.Item label="Destination">
                    {data.pod_destination}
                  </LabeledList.Item>
                </>
              )}
              <LabeledList.Item
                label={data.pod_personnel ? 'Occupants' : 'Capacity'}
              >
                <ProgressBar
                  value={data.pod_capacity}
                  minValue={0}
                  maxValue={data.pod_max_capacity}
                  ranges={{
                    good: [0, data.pod_max_capacity * 0.7],
                    average: [
                      data.pod_max_capacity * 0.7,
                      data.pod_max_capacity * 0.9,
                    ],
                    bad: [data.pod_max_capacity * 0.9, data.pod_max_capacity],
                  }}
                >
                  {data.pod_capacity} / {data.pod_max_capacity}
                </ProgressBar>
              </LabeledList.Item>
            </LabeledList>
            {!!data.pod_docked && (
              <>
                {!!data.pod_personnel && (
                  <NoticeBox mt={1}>
                    Click the pod to board, or drag a person onto it to assist
                    them. Move or use Eject Personnel Pod to leave while docked.
                  </NoticeBox>
                )}
                {!data.pod_personnel && !data.pod_open && (
                  <NoticeBox mt={1}>
                    Interact with the pod itself to open it for loading.
                  </NoticeBox>
                )}
                <Stack mt={1}>
                  {!data.pod_personnel && (
                    <Stack.Item>
                      <Button
                        content="Load"
                        disabled={disabled || !data.pod_open}
                        icon="box"
                        onClick={() => act('load')}
                      />
                    </Stack.Item>
                  )}
                  <Stack.Item>
                    <Button
                      content={data.pod_personnel ? 'Eject Occupants' : 'Unload'}
                      disabled={
                        disabled || (!data.pod_personnel && !data.pod_open)
                      }
                      icon="box-open"
                      onClick={() => act('unload')}
                    />
                  </Stack.Item>
                  <Stack.Item grow>
                    <Button
                      fluid
                      color="good"
                      content="Send Pod"
                      disabled={disabled || !data.linked}
                      icon="rocket"
                      onClick={() => act('send')}
                    />
                  </Stack.Item>
                </Stack>
              </>
            )}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
};
