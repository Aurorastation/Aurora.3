import {
  Box,
  Button,
  Icon,
  LabeledList,
  ProgressBar,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export type AdvancedAirlockConsoleData = {
  chamber_pressure: number;
  controller_powered: BooleanLike;
  cycle_status: string;
  exterior_door_lock: string;
  exterior_door_power?: BooleanLike;
  exterior_door_state: string;
  has_exterior_sensor: boolean;
  external_pressure: number;
  interior_door_lock: string;
  interior_door_power?: BooleanLike;
  interior_door_state: string;
  has_interior_sensor: boolean;
  internal_pressure: number;
  pump_status: 'off' | 'release' | 'siphon' | 'unknown';
  processing: boolean;
  purge: boolean;
  secure: boolean;
  fast_cycle: BooleanLike;
  activity?: string;
  fault: BooleanLike;
};

const doorStatus = (state: string, lock: string, power?: BooleanLike) => {
  if (power === undefined || power === null) {
    return 'No Response';
  }
  return `${state === 'open' ? 'Open' : 'Closed'} / ${lock === 'locked' ? 'Bolted' : 'Unbolted'} (${power ? 'Online' : 'No Power'})`;
};

const doorColor = (state: string, power?: BooleanLike) => {
  if (power === undefined || power === null) {
    return 'yellow';
  }
  return !power ? 'red' : state === 'open' ? 'yellow' : 'green';
};

const pumpStatus = (status: AdvancedAirlockConsoleData['pump_status']) => {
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

export const AirlockConsoleAdvanced = (props) => {
  const { act, data } = useBackend<AdvancedAirlockConsoleData>();

  return (
    <Window>
      <Window.Content scrollable>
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
              <LabeledList.Item
                label="Activity"
                color={
                  data.fault ? 'red' : data.processing ? 'yellow' : 'label'
                }
              >
                {!!data.processing && <Icon name="spinner" spin mr={1} />}
                {data.activity}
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
              <LabeledList.Item label="External Pressure">
                {data.has_exterior_sensor ? (
                  <ProgressBar
                    ranges={{
                      average: [120, Infinity],
                      good: [80, 120],
                      bad: [-Infinity, 80],
                    }}
                    value={data.external_pressure}
                    minValue={0}
                    maxValue={200}
                  >
                    {data.external_pressure} kPa
                  </ProgressBar>
                ) : (
                  <Box>Error - No Sensor Detected</Box>
                )}
              </LabeledList.Item>
              <LabeledList.Item label="Chamber Pressure">
                <ProgressBar
                  ranges={{
                    average: [120, Infinity],
                    good: [80, 120],
                    bad: [-Infinity, 80],
                  }}
                  value={data.chamber_pressure}
                  minValue={0}
                  maxValue={200}
                >
                  {data.chamber_pressure} kPa
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Internal Pressure">
                {data.has_interior_sensor ? (
                  <ProgressBar
                    ranges={{
                      average: [120, Infinity],
                      good: [80, 120],
                      bad: [-Infinity, 80],
                    }}
                    value={data.internal_pressure}
                    minValue={0}
                    maxValue={200}
                  >
                    {data.internal_pressure} kPa
                  </ProgressBar>
                ) : (
                  <Box>Error - No Sensor Detected</Box>
                )}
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
          <Box>
            <Button
              content="Fast"
              icon="gauge-high"
              tooltip="Prioritizes airlock speed at the expense of some lost air."
              selected={!!data.fast_cycle}
              onClick={() => act('command', { command: 'fast_cycle' })}
            />
            <Button
              content="Total"
              icon="wind"
              tooltip="Prioritizes total depressurization and air exchange at the expense of speed."
              selected={!data.fast_cycle}
              onClick={() => act('command', { command: 'total_cycle' })}
            />
          </Box>
          <Box>
            <Button
              content="Purge"
              icon="refresh"
              tooltip="Pumps all air out of the airlock before refilling it; removed air will be pumped in the same direction as the airlock is cycled, if multiple outflow targets exist."
              disabled={!data.processing}
              color={!data.processing ? null : 'red'}
              onClick={() => act('command', { command: 'purge' })}
            />
            <Button
              content="Secure"
              icon={data.secure ? 'locked' : 'unlocked'}
              tooltip="Bolts airlock doors during cycles. Default enabled; use extreme caution if disabling."
              disabled={!data.processing}
              color={!data.secure ? 'green' : 'red'}
              onClick={() => act('command', { command: 'secure' })}
            />
          </Box>
        </Section>
      </Window.Content>
    </Window>
  );
};
