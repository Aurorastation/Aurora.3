import {
  Box,
  Button,
  Input,
  LabeledControls,
  LabeledList,
  ProgressBar,
  Section,
  Table,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export type GPSData = {
  own_tag: string;
  tracking_list: Tracking[];
  compass_list: string[];
  powered: BooleanLike;
  transmitting: BooleanLike;
  receiving: BooleanLike;
  has_cell: BooleanLike;
  uses_cell: BooleanLike;
  charge: number;
};

type Tracking = {
  tag: string;
  gps: GPSDevice;
};

type GPSDevice = {
  tag: string;
  pos_x: number;
  pos_y: number;
  pos_z: number;
  area: string;
  emped: BooleanLike;
  powered: BooleanLike;
  offline_for: number;
  compass_color: string;
};

export const GPS = (props) => {
  const { act, data } = useBackend<GPSData>();
  const formatOfflineAge = (seconds: number) => {
    const minutes = Math.floor(seconds / 60);
    const remainingSeconds = seconds % 60;
    return `${minutes}:${remainingSeconds.toString().padStart(2, '0')} ago`;
  };

  return (
    <Window>
      <Window.Content scrollable>
        <Section
          title="Controls"
          buttons={
            <>
              <Button
                content="Track All"
                disabled={!data.receiving}
                onClick={() => act('add_all')}
              />
              <Button
                content="Untrack All"
                disabled={!data.receiving}
                onClick={() => act('clear_all')}
              />
            </>
          }
        >
          <Box mb={1}>
            <LabeledList>
              <LabeledList.Item label="Modes">
                <Button
                  icon="upload"
                  selected={data.transmitting}
                  color={data.transmitting ? 'good' : 'bad'}
                  content="TX"
                  tooltip={
                    `TX: Broadcast this GPS unit's location to other GPS ` +
                    `receivers.${data.uses_cell ? '' : ' Always on.'}`
                  }
                  disabled={data.uses_cell && !data.has_cell}
                  onClick={
                    data.uses_cell ? () => act('toggle_transmit') : undefined
                  }
                  mr={1}
                />
                <Button
                  icon="download"
                  selected={data.receiving}
                  color={data.receiving ? 'good' : 'bad'}
                  content="RX"
                  tooltip={
                    `RX: Receive locations broadcast by other GPS units.` +
                    `${data.uses_cell ? '' : ' Always on.'}`
                  }
                  disabled={data.uses_cell && !data.has_cell}
                  onClick={
                    data.uses_cell ? () => act('toggle_receive') : undefined
                  }
                />
              </LabeledList.Item>
              {data.uses_cell && (
                <LabeledList.Item label="Battery">
                  {data.has_cell ? (
                    <ProgressBar value={data.charge / 100}>
                      {Math.round(data.charge)}%
                    </ProgressBar>
                  ) : (
                    'No cell installed'
                  )}
                </LabeledList.Item>
              )}
            </LabeledList>
          </Box>
          <LabeledControls>
            <LabeledControls.Item label="Set New Tag">
              <Input
                placeholder={data.own_tag}
                disabled={!data.powered}
                onChange={(value) => act('tag', { tag: value })}
              />
            </LabeledControls.Item>
            <LabeledControls.Item label="Track New Tag">
              <Input
                disabled={!data.receiving}
                onChange={(value) => act('add_tag', { add_tag: value })}
              />
            </LabeledControls.Item>
          </LabeledControls>
        </Section>
        <Section title="Tracking">
          <Table>
            <Table.Row header>
              <Table.Cell>Tag</Table.Cell>
              <Table.Cell>Location</Table.Cell>
              <Table.Cell>Area</Table.Cell>
              <Table.Cell>Remove</Table.Cell>
              <Table.Cell>C-Track</Table.Cell>
            </Table.Row>
            {data.tracking_list.map((track) => (
              <Table.Row key={track.tag}>
                <Table.Cell>{track.gps.tag}</Table.Cell>
                <Table.Cell>
                  {track.gps.pos_x}, {track.gps.pos_y}, {track.gps.pos_z}
                </Table.Cell>
                <Table.Cell>
                  {track.gps.powered
                    ? track.gps.area
                    : `Offline (${formatOfflineAge(track.gps.offline_for)})`}
                </Table.Cell>
                <Table.Cell>
                  <Button
                    content="Untrack"
                    disabled={
                      !data.receiving || data.own_tag === track.gps.tag
                    }
                    onClick={() =>
                      act('remove_tag', { remove_tag: track.gps.tag })
                    }
                  />
                </Table.Cell>
                <Table.Cell>
                  <Button
                    content="Compass"
                    disabled={
                      !data.receiving ||
                      data.own_tag === track.gps.tag ||
                      !track.gps.powered
                    }
                    selected={data.compass_list?.includes(track.gps.tag)}
                    onClick={() => act('compass', { compass: track.gps.tag })}
                  />
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        </Section>
      </Window.Content>
    </Window>
  );
};
