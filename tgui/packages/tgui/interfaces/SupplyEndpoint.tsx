import {
  Button,
  Icon,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
  Tooltip,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend, useLocalState } from '../backend';
import { Window } from '../layouts';

type Receiver = {
  name: string;
  network_id: string;
  ref: string;
};

type SupplyPlatform = Receiver & {
  can_send: BooleanLike;
  can_disconnect: BooleanLike;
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
  computer_name: string;
  delayed_launch: BooleanLike;
  fuel_available: number;
  fuel_hydrogen: number;
  fuel_phoron: number;
  fuel_tank?: string;
  fuel_per_flight: number;
  phoron_per_flight: number;
  pads?: Receiver[];
  endpoint_type: 'platform' | 'receiver';
  network_id: string;
  operational: BooleanLike;
  busy: BooleanLike;
  linked: BooleanLike;
  linked_id?: string;
  shared_receiver?: BooleanLike;
  platforms?: SupplyPlatform[];
  receivers?: Receiver[];
  drop_zones?: DropZone[];
  drop_beacons?: DropZone[];
  stored_metal?: number;
  pod_metal_cost?: number;
  metal_capacity?: number;
  bays?: SupplyEndpointData[];
  any_bay_busy?: BooleanLike;
  pod_exists?: BooleanLike;
  pod_docked: BooleanLike;
  pod_state?: string;
  pod_launch_scheduled: BooleanLike;
  pod_launch_eta: number;
  pod_eta: number;
  pod_incoming: BooleanLike;
  pod_destination?: string;
  pod_open?: BooleanLike;
  pod_personnel: BooleanLike;
  pod_capacity: number;
  pod_max_capacity: number;
  pod_fuel: number;
  pod_fuel_hydrogen: number;
  pod_fuel_phoron: number;
  pod_fuel_flights: number;
  pod_fuel_capacity: number;
  pod_can_send: BooleanLike;
  pod_can_drop: BooleanLike;
};

export const SupplyEndpoint = (props) => {
  const { act: backendAct, data: backendData } =
    useBackend<SupplyEndpointData>();
  const [selectedBay, setSelectedBay] = useLocalState<number>('bay', 0);
  const bayIndex = Math.min(selectedBay, (backendData.bays?.length || 1) - 1);
  const data = {
    ...backendData,
    ...backendData.bays?.[bayIndex],
  };
  const act = (action: string, params = {}) =>
    backendAct(action, { ...params, bay: bayIndex + 1 });
  const disabled = !data.operational || !!data.busy;

  if (!data.pad_linked) {
    return (
      <Window title={data.computer_name} theme="hephaestus">
        <Window.Content scrollable>
          <Section
            title={
              <SupplySectionTitle
                title="Nearby Landing Pads"
                hint="Link this computer to a nearby landing pad to operate it."
              />
            }
          >
            {!data.pads?.length && (
              <NoticeBox>
                No unassigned pad is within connection range.
              </NoticeBox>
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
          <SupplyFuel data={data} act={act} />
        </Window.Content>
      </Window>
    );
  }

  return (
    <Window title={data.computer_name} theme="hephaestus">
      <Window.Content scrollable>
        {!!backendData.bays?.length && (
          <Section title="Receiver Bays">
            {backendData.bays.map((bay, index) => (
              <Button
                key={bay.network_id}
                content={`Bay ${index + 1}${bay.busy ? ' (Busy)' : ''}`}
                selected={bayIndex === index}
                onClick={() => setSelectedBay(index)}
              />
            ))}
          </Section>
        )}
        {!data.operational && (
          <NoticeBox danger>The endpoint is not operational.</NoticeBox>
        )}
        <SupplyFuel data={data} act={act} />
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
            {data.shared_receiver ? (
              <LabeledList.Item label="Connected platforms">
                {data.platforms?.length || 0} / 2
              </LabeledList.Item>
            ) : (
              <LabeledList.Item label="Linked endpoint">
                {data.linked_id || 'None'}
              </LabeledList.Item>
            )}
          </LabeledList>
          <Button
            mt={1}
            content="Unlink Pad"
            disabled={disabled || !!backendData.any_bay_busy}
            icon="unlink"
            onClick={() => act('unlink_pad')}
          />
          <Button.Checkbox
            mt={1}
            checked={!!data.delayed_launch}
            content="Delayed Launch (10s)"
            tooltip="Wait ten seconds before takeoff. Applies to future launch orders."
            disabled={!data.computer_operational}
            onClick={() => act('toggle_launch_delay')}
          />
          {!!data.linked && !data.shared_receiver && (
            <Button
              mt={1}
              color="bad"
              content="Disconnect"
              disabled={disabled}
              icon="unlink"
              onClick={() => act('disconnect')}
            />
          )}
          {!!data.shared_receiver && (
            <Stack vertical mt={1}>
              {data.platforms?.map((platform) => (
                <Stack.Item key={platform.ref}>
                  <Button
                    fluid
                    content={`Disconnect ${platform.network_id}`}
                    tooltip={platform.name}
                    icon="unlink"
                    disabled={
                      !data.computer_operational || !platform.can_disconnect
                    }
                    onClick={() =>
                      act('disconnect_platform', { ref: platform.ref })
                    }
                  />
                </Stack.Item>
              ))}
            </Stack>
          )}
        </Section>

        {data.endpoint_type === 'platform' && !data.linked && (
          <Section title="Available Shipboard Docks">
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
                {data.stored_metal}/{data.metal_capacity || data.pod_metal_cost}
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
          <Section
            title={
              <SupplySectionTitle
                title="Away-site Delivery"
                hint={
                  'Launch a one-way delivery within one overmap tile. Shuttle zones ' +
                  'use a random clear spot. Beacon drops land within two tiles of ' +
                  'the beacon, on another z-level and another ship or site. The pod stays there.' +
                  (data.pod_personnel
                    ? ' Occupants can leave after touchdown.'
                    : ' Open it to unload the cargo.')
                }
              />
            }
          >
            {!data.drop_zones?.length && !data.drop_beacons?.length && (
              <NoticeBox>
                No landing zones or beacons are in drop range.
              </NoticeBox>
            )}
            <Stack vertical>
              {data.drop_zones?.map((zone) => (
                <Stack.Item key={zone.ref}>
                  <Button
                    fluid
                    content={`Launch to ${zone.site} - ${zone.name}`}
                    disabled={
                      disabled || !data.pod_docked || !data.pod_can_drop
                    }
                    icon="parachute-box"
                    onClick={() => act('drop', { ref: zone.ref })}
                  />
                </Stack.Item>
              ))}
              {data.drop_beacons?.map((beacon) => (
                <Stack.Item key={beacon.ref}>
                  <Button
                    fluid
                    content={`Launch to ${beacon.site} - ${beacon.name}`}
                    disabled={
                      disabled || !data.pod_docked || !data.pod_can_drop
                    }
                    icon="broadcast-tower"
                    onClick={() => act('drop', { ref: beacon.ref })}
                  />
                </Stack.Item>
              ))}
            </Stack>
          </Section>
        )}

        {!!(data.pod_exists || data.pod_docked) && (
          <Section
            title={
              data.pod_personnel ? (
                'Personnel Pod'
              ) : (
                <SupplySectionTitle
                  title="Supply Pod"
                  hint="Interact with the pod itself to open it for loading."
                />
              )
            }
          >
            {!!data.pod_incoming && data.pod_eta > 0 && data.pod_eta <= 10 && (
              <NoticeBox danger>
                Pod landing in {data.pod_eta} seconds. Keep the landing zone
                clear!
              </NoticeBox>
            )}
            <LabeledList>
              <LabeledList.Item label="State">
                {data.pod_state || 'Unavailable'}
              </LabeledList.Item>
              {!!data.pod_launch_scheduled && (
                <>
                  <LabeledList.Item label="Launch in">
                    {data.pod_launch_eta} seconds
                  </LabeledList.Item>
                  <LabeledList.Item label="Destination">
                    {data.pod_destination}
                  </LabeledList.Item>
                </>
              )}
              {data.pod_eta > 0 && (
                <>
                  <LabeledList.Item
                    label={
                      data.pod_incoming ? 'Incoming pod' : 'Time to arrival'
                    }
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
                {!!data.pod_launch_scheduled && (
                  <Button
                    mt={1}
                    color="bad"
                    icon="ban"
                    content="Cancel Launch"
                    disabled={!data.computer_operational}
                    onClick={() => act('cancel_launch')}
                  />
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
                      content={
                        data.pod_personnel ? 'Eject Occupants' : 'Unload'
                      }
                      disabled={
                        disabled || (!data.pod_personnel && !data.pod_open)
                      }
                      icon="box-open"
                      onClick={() => act('unload')}
                    />
                  </Stack.Item>
                  {!data.shared_receiver && (
                    <Stack.Item grow>
                      <Button
                        fluid
                        color="good"
                        content="Send Pod"
                        disabled={
                          disabled || !data.linked || !data.pod_can_send
                        }
                        icon="rocket"
                        onClick={() => act('send')}
                      />
                    </Stack.Item>
                  )}
                </Stack>
                {!!data.shared_receiver && (
                  <Stack vertical mt={1}>
                    {!data.platforms?.length && (
                      <Stack.Item>
                        <NoticeBox>
                          No planetside platforms are connected.
                        </NoticeBox>
                      </Stack.Item>
                    )}
                    {data.platforms?.map((platform) => (
                      <Stack.Item key={platform.ref}>
                        <Button
                          fluid
                          color="good"
                          content={`Send to ${platform.name} — ${platform.network_id}`}
                          icon="rocket"
                          disabled={disabled || !platform.can_send}
                          onClick={() => act('send', { ref: platform.ref })}
                        />
                      </Stack.Item>
                    ))}
                  </Stack>
                )}
              </>
            )}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
};

const SupplyFuel = (props: {
  data: SupplyEndpointData;
  act: (action: string) => void;
}) => {
  const { data, act } = props;
  return (
    <Section
      title={
        <SupplySectionTitle
          title="Fuel"
          hint={
            `Each flight uses ${data.fuel_per_flight} mol of hydrogen or ` +
            `${data.phoron_per_flight} mol of phoron. Pods must use one fuel ` +
            'type and be empty before switching. Outbound pad transfers need ' +
            "a return reserve; one-way drops need one flight's fuel."
          }
        />
      }
    >
      <LabeledList>
        <LabeledList.Item label="Installed tank">
          {data.fuel_tank || 'None'}
        </LabeledList.Item>
        <LabeledList.Item label="Tank hydrogen">
          {data.fuel_hydrogen.toFixed(2)} mol
        </LabeledList.Item>
        <LabeledList.Item label="Tank phoron">
          {data.fuel_phoron.toFixed(2)} mol
        </LabeledList.Item>
        {!!data.pod_exists && (
          <>
            <LabeledList.Item label="Pod fuel type">
              {data.pod_fuel_phoron > 0 && data.pod_fuel_hydrogen > 0
                ? 'Invalid mixture'
                : data.pod_fuel_phoron > 0
                  ? 'Phoron'
                  : data.pod_fuel_hydrogen > 0
                    ? 'Hydrogen'
                    : 'Empty'}
            </LabeledList.Item>
            <LabeledList.Item label="Pod reserve">
              <ProgressBar
                value={data.pod_fuel}
                minValue={0}
                maxValue={data.pod_fuel_capacity}
              >
                {data.pod_fuel.toFixed(2)} / {data.pod_fuel_capacity} mol
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Flights available">
              {data.pod_fuel_flights.toFixed(2)}
            </LabeledList.Item>
          </>
        )}
      </LabeledList>
      <Button
        mt={1}
        content="Refuel Pod"
        icon="gas-pump"
        disabled={
          !data.operational ||
          !!data.busy ||
          !data.pod_docked ||
          data.fuel_available <= 0 ||
          (data.pod_fuel_hydrogen > 0 && data.pod_fuel_phoron > 0) ||
          (data.pod_fuel_hydrogen > 0 && data.fuel_hydrogen <= 0) ||
          (data.pod_fuel_phoron > 0 && data.fuel_phoron <= 0) ||
          data.pod_fuel >= data.pod_fuel_capacity
        }
        onClick={() => act('refuel')}
      />
      <Button
        mt={1}
        content="Eject Tank"
        icon="eject"
        disabled={!data.computer_operational || !data.fuel_tank}
        onClick={() => act('eject_fuel_tank')}
      />
    </Section>
  );
};

const SupplySectionTitle = (props: { title: string; hint: string }) => (
  <>
    {props.title}
    <Tooltip content={props.hint}>
      <Icon name="question-circle" color="label" ml={1} />
    </Tooltip>
  </>
);
