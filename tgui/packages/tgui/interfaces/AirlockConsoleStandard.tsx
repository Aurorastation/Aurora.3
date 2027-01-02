import {
  Box,
  Button,
  Icon,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type ComponentLink = {
  linked: BooleanLike;
  count?: number;
  name?: string | null;
  online?: BooleanLike;
};

export type StandardAirlockConsoleData = {
  chamber_pressure?: number;
  component_links?: Record<string, ComponentLink>;
  configured?: BooleanLike;
  controller_powered: BooleanLike;
  cycle_status?: string;
  external_air_cycling?: BooleanLike;
  exterior_door_lock?: string;
  exterior_door_power?: BooleanLike;
  exterior_door_state?: string;
  frequency?: number;
  has_setup_skill?: BooleanLike;
  id_tag?: string;
  interior_door_lock?: string;
  interior_door_power?: BooleanLike;
  interior_door_state?: string;
  panel_open?: BooleanLike;
  pump_status?: 'off' | 'release' | 'siphon' | 'unknown';
  processing?: boolean;
  ready_to_activate?: BooleanLike;
  setup_available?: BooleanLike;
  setup_mode: BooleanLike;
};

const setupComponents = [
  { slot: 'interior_door', label: 'Interior Door', required: true },
  { slot: 'exterior_door', label: 'Exterior Door', required: true },
  { slot: 'chamber_pump', label: 'Chamber Vent Pump', required: true },
  { slot: 'chamber_sensor', label: 'Chamber Sensor', required: true },
  { slot: 'interior_button', label: 'Interior Access Button', required: true },
  { slot: 'exterior_button', label: 'Exterior Access Button', required: true },
  { slot: 'exterior_sensor', label: 'Exterior Sensor', required: false },
  { slot: 'pump_out_internal', label: 'Out Vent', required: false },
  { slot: 'pump_out_external', label: 'Exterior Vent', required: false },
];

const doorStatus = (state = 'closed', lock = 'unknown', power?: BooleanLike) => {
  if (power === undefined || power === null) {
    return 'No Response';
  }
  return `${state === 'open' ? 'Open' : 'Closed'} / ${lock === 'locked' ? 'Bolted' : 'Unbolted'} (${power ? 'Online' : 'No Power'})`;
};

const doorColor = (state = 'closed', power?: BooleanLike) => {
  if (power === undefined || power === null) {
    return 'yellow';
  }
  return !power ? 'red' : state === 'open' ? 'yellow' : 'green';
};

const pumpStatus = (status?: StandardAirlockConsoleData['pump_status']) => {
  switch (status) {
    case 'release':
      return 'Pressurizing';
    case 'siphon':
      return 'Depressurizing';
    case 'off':
      return 'Off';
    default:
      return 'No Response';
  }
};

export const AirlockConsoleStandard = (props) => {
  const { act, data } = useBackend<StandardAirlockConsoleData>();

  const chamberSensorLink = data.component_links?.chamber_sensor;
  const chamberSensorNeedsClose =
    !!chamberSensorLink?.linked && !chamberSensorLink?.online;
  const hasPartialExternalVents =
    !data.external_air_cycling &&
    (!!data.component_links?.pump_out_internal?.linked ||
      !!data.component_links?.pump_out_external?.linked);

  return (
    <Window>
      <Window.Content scrollable>
        {data.setup_mode ? (
          <Section
            title="Airlock Setup"
            buttons={
              <Button
                icon="sync"
                content="Refresh"
                onClick={() => act('refresh')}
              />
            }
          >
            {!data.setup_available && (
              <NoticeBox danger>
                Controller is not wired yet. Insert cables before finishing.
              </NoticeBox>
            )}
            {!!data.configured && !!data.panel_open && (
              <NoticeBox info>
                Maintenance panel is open. Close the panel with a screwdriver to
                return to airlock controls.
              </NoticeBox>
            )}
            <Box mb={1} color="label">
              Use a multitool on this controller to buffer it, then use the
              multitool on each door, vent pump, sensor, and access button to
              link them.
            </Box>
            <LabeledList>
              {setupComponents.map(({ slot, label, required }) => {
                const link = data.component_links?.[slot];
                const linked = !!link?.linked;
                const count = link?.count ?? 0;
                const isPanelOpen = linked && !link?.online;

                const color = linked
                  ? isPanelOpen
                    ? 'average'
                    : 'good'
                  : required
                    ? 'bad'
                    : 'label';

                const icon = linked
                  ? isPanelOpen
                    ? 'exclamation-triangle'
                    : 'check-circle'
                  : required
                    ? 'times-circle'
                    : 'minus-circle';

                const statusText = linked
                  ? isPanelOpen
                    ? 'Linked (Close panel)'
                    : count > 1
                      ? `Connected (${count}x)`
                      : 'Connected'
                  : required
                    ? 'Not Linked'
                    : 'Optional (Not Linked)';

                return (
                  <LabeledList.Item
                    key={slot}
                    label={`${label}${required ? '' : ' (Opt.)'}`}
                  >
                    <Box color={color}>
                      <Icon name={icon} mr={0.75} />
                      {statusText}
                    </Box>
                  </LabeledList.Item>
                );
              })}
            </LabeledList>
            {data.external_air_cycling ? (
              <Box color="good" mt={1}>
                <Icon name="wind" mr={0.75} />
                External air cycling enabled (purges chamber between cycles).
              </Box>
            ) : hasPartialExternalVents ? (
              <Box color="average" mt={1}>
                <Icon name="exclamation-triangle" mr={0.75} />
                Link both Out and Exterior vents to enable external air cycling.
              </Box>
            ) : null}
            <Stack mt={2} align="center">
              <Stack.Item>
                <Button
                  content={data.configured ? 'Update Airlock' : 'Finish Airlock'}
                  icon="check"
                  color="good"
                  disabled={!data.ready_to_activate}
                  onClick={() => act('finish_setup')}
                />
              </Stack.Item>
              <Stack.Item grow>
                {!data.ready_to_activate ? (
                  <Box color="label" ml={1}>
                    {!data.setup_available
                      ? 'Wire the controller first.'
                      : !data.has_setup_skill
                        ? 'Requires Trained atmospherics skill to finalize.'
                        : 'Link all required components to finish.'}
                  </Box>
                ) : chamberSensorNeedsClose ? (
                  <Box color="average" ml={1}>
                    Close the chamber sensor panel so pressure updates.
                  </Box>
                ) : null}
              </Stack.Item>
            </Stack>
          </Section>
        ) : (
          <>
            <Section title="Status">
              <Box>
                <LabeledList>
                  <LabeledList.Item
                    label="Controller Power"
                    color={data.controller_powered ? 'green' : 'red'}
                  >
                    {data.controller_powered ? 'Online' : 'No Power'}
                  </LabeledList.Item>
                  <LabeledList.Item
                    label="Cycle"
                    color={data.processing ? 'yellow' : 'green'}
                  >
                    {data.cycle_status}
                  </LabeledList.Item>
                  <LabeledList.Item label="Pump">
                    {pumpStatus(data.pump_status)}
                  </LabeledList.Item>
                  <LabeledList.Item
                    label="Exterior Door"
                    color={doorColor(
                      data.exterior_door_state,
                      data.exterior_door_power,
                    )}
                  >
                    {doorStatus(
                      data.exterior_door_state,
                      data.exterior_door_lock,
                      data.exterior_door_power,
                    )}
                  </LabeledList.Item>
                  <LabeledList.Item
                    label="Interior Door"
                    color={doorColor(
                      data.interior_door_state,
                      data.interior_door_power,
                    )}
                  >
                    {doorStatus(
                      data.interior_door_state,
                      data.interior_door_lock,
                      data.interior_door_power,
                    )}
                  </LabeledList.Item>
                  <LabeledList.Item label="Chamber Pressure">
                    <ProgressBar
                      ranges={{
                        average: [120, Infinity],
                        good: [80, 120],
                        bad: [-Infinity, 80],
                      }}
                      value={data.chamber_pressure ?? 0}
                      minValue={0}
                      maxValue={200}
                    >
                      {data.chamber_pressure ?? 0} kPa
                    </ProgressBar>
                  </LabeledList.Item>
                </LabeledList>
              </Box>
            </Section>
            <Section title="Controls">
              <Box>
                <Button
                  content="Cycle to Exterior"
                  icon="arrow-right-from-bracket"
                  onClick={() => act('command', { command: 'cycle_ext' })}
                />
                <Button
                  content="Cycle to Interior"
                  icon="arrow-right-to-bracket"
                  onClick={() => act('command', { command: 'cycle_int' })}
                />
                <Button
                  content="Abort"
                  icon="ban"
                  disabled={!data.processing}
                  color={data.processing ? 'red' : null}
                  onClick={() => act('command', { command: 'abort' })}
                />
              </Box>
              <Box>
                <Button
                  content="Force Exterior Door"
                  icon="circle-exclamation"
                  color="yellow"
                  onClick={() => act('command', { command: 'force_ext' })}
                />
                <Button
                  content="Force Interior Door"
                  icon="circle-exclamation"
                  color="yellow"
                  onClick={() => act('command', { command: 'force_int' })}
                />
              </Box>
            </Section>
          </>
        )}
      </Window.Content>
    </Window>
  );
};
