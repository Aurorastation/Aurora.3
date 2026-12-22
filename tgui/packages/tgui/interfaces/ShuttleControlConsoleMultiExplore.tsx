import { Box, Button, LabeledList, Section } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { MinimapView } from './common/MinimapView';

export type ShuttleControlConsoleMultiExploreData = {
  shuttle_status: string;
  shuttle_state: string;
  ignition_seconds: number;
  arrival_seconds: number;
  docking_progress: string | null;
  has_docking: boolean;
  docking_status: string;
  docking_override: boolean;
  can_launch: boolean;
  can_cancel: boolean;
  can_force: boolean;
  can_pick: boolean;
  destination_name: string;
  destination_map_image: any; // base64 icon
  destination_x: number;
  destination_y: number;
  fuel_usage: number;
  remaining_fuel: number;
  fuel_span: string;
};

export const ShuttleControlConsoleMultiExplore = (props) => {
  const { act, data } = useBackend<ShuttleControlConsoleMultiExploreData>();

  return (
    <Window>
      <Window.Content scrollable>
        <Section title="Shuttle Status">
          <Box pb={1}>{data.shuttle_status}</Box>
          <Box>
            <LabeledList>
              <LabeledList.Item label="Engines">
                {data.shuttle_state === 'idle'
                  ? 'Idle'
                  : data.shuttle_state === 'warmup'
                    ? data.ignition_seconds
                      ? `Ignition (${data.ignition_seconds} s)`
                      : 'Ready'
                    : data.shuttle_state === 'in_transit'
                      ? `Landing in ${data.arrival_seconds} s`
                      : 'Error'}
              </LabeledList.Item>
              {data.has_docking ? (
                <LabeledList.Item label="Docking Status">
                  {data.docking_status === 'docked'
                    ? 'Docked'
                    : data.docking_status === 'docking'
                      ? data.docking_override
                        ? 'Docking-Manual'
                        : 'Docking'
                      : data.docking_status === 'undocking'
                        ? data.docking_override
                          ? 'Undocking-Manual'
                          : 'Undocking'
                        : data.docking_status === 'undocked'
                          ? 'Undocked'
                          : 'Error'}
                </LabeledList.Item>
              ) : null}
              {data.docking_progress && (
                <LabeledList.Item label="Airlocks">
                  {data.docking_progress}
                </LabeledList.Item>
              )}
            </LabeledList>
          </Box>
        </Section>
        <Section title="Destination Control">
          <Box pb={1}>
            <LabeledList>
              <LabeledList.Item label="Current Destination">
                {data.destination_name}
              </LabeledList.Item>
            </LabeledList>
          </Box>
          <Box pb={1}>
            <Button
              content="Choose Destination"
              icon="plane-arrival"
              disabled={!data.can_pick}
              onClick={() => act('pick')}
            />
          </Box>
          {data.fuel_usage ? (
            <Box>
              <LabeledList>
                <LabeledList.Item label="Est. Delta-V Budget">
                  {data.remaining_fuel} m/s
                </LabeledList.Item>
                <LabeledList.Item label="Avg. Delta-V Per Maneuver">
                  {data.fuel_usage} m/s
                </LabeledList.Item>
              </LabeledList>
            </Box>
          ) : null}
        </Section>

        {data.destination_map_image ? (
          <Section title="Scan">
            {MinimapView({
              map_image: data.destination_map_image,
              x: data.destination_x,
              y: data.destination_y,
            })}
          </Section>
        ) : (
          ''
        )}
        <Section title="Shuttle Control">
          <Button
            content="Launch Shuttle"
            icon="rocket"
            disabled={!data.can_launch}
            onClick={() => act('move')}
          />
          <Button
            content="Cancel Launch"
            icon="ban"
            disabled={!data.can_cancel}
            onClick={() => act('cancel')}
          />
          <Button
            content="Force Launch"
            icon="triangle-exclamation"
            color="red"
            disabled={!data.can_force}
            onClick={() => act('force')}
          />
        </Section>
      </Window.Content>
    </Window>
  );
};
