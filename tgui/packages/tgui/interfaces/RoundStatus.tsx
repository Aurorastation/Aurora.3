import { Box, Button, LabeledList, Section, Table } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export type RoundData = {
  gamemode: string;
  round_duration: string;
  evacuation_is_idle: BooleanLike;
  time_left: number;
  waiting_to_leave: BooleanLike;
  round_delayed: BooleanLike;
  can_manage_players: BooleanLike;
  can_manage_evacuation: BooleanLike;
  can_manage_antagonists: BooleanLike;

  antagonist_types: string[];
  antagonists: Antagonist[];
  nuke_disks: NukeDisk[];
};

type Antagonist = {
  role: string;
  name: string;
  stat: number;
  ref: string;
};

type NukeDisk = {
  location_name: string;
  x: number;
  y: number;
  z: number;
};

export const RoundStatus = (props) => {
  const { act, data } = useBackend<RoundData>();

  return (
    <Window theme="admin">
      <Window.Content scrollable>
        <Section title="Round Status">
          <LabeledList>
            <LabeledList.Item label="Current Game Mode">
              {data.gamemode}
            </LabeledList.Item>
            <LabeledList.Item label="Round Duration">
              {data.round_duration}
            </LabeledList.Item>
            <LabeledList.Item label="Evacuation">
              {!data.can_manage_evacuation ? (
                data.evacuation_is_idle ? 'Idle' : 'In progress'
              ) : data.evacuation_is_idle ? (
                <Button
                  content="Call"
                  icon="exclamation-triangle"
                  color="red"
                  onClick={() => act('call_shuttle', { call_shuttle: '1' })}
                />
              ) : (
                <Button
                  content="Recall"
                  icon="exclamation-triangle"
                  color="red"
                  onClick={() => act('call_shuttle', { call_shuttle: '2' })}
                />
              )}
            </LabeledList.Item>
          </LabeledList>
        </Section>
        {data.antagonists?.length ? <Antagonists /> : ''}
        {data.nuke_disks?.length ? <NukeDisks /> : ''}
      </Window.Content>
    </Window>
  );
};

export const Antagonists = (props) => {
  const { act, data } = useBackend<RoundData>();

  return (
    <Section title="Antagonists">
      {data.antagonist_types.map((antag_type) => (
        <Section title={antag_type} key={antag_type}>
          <Table>
            {data.antagonists
              .filter((antag) => antag.role === antag_type)
              .map((antag) => (
                <Table.Row key={antag.ref}>
                  <Table.Cell>
                    {antag.name}{' '}
                    {antag.stat === 1 ? (
                      <Box as="span" color="average">
                        (UNCONSCIOUS)
                      </Box>
                    ) : antag.stat === 2 ? (
                      <Box as="span" bold color="red">
                        (DEAD)
                      </Box>
                    ) : (
                      ''
                    )}
                  </Table.Cell>
                  {!!data.can_manage_antagonists && (
                    <Table.Cell>
                      <Button
                        content="Manage"
                        onClick={() =>
                          act('manage_antagonist', { target: antag.ref })
                        }
                      />
                    </Table.Cell>
                  )}
                  {!!data.can_manage_players && (
                    <Table.Cell>
                      <Button
                        content="PM"
                        onClick={() =>
                          act('private_message', {
                            private_message: antag.ref,
                          })
                        }
                      />
                      |{' '}
                      <Button
                        content="PP"
                        onClick={() =>
                          act('show_player_panel', {
                            show_player_panel: antag.ref,
                          })
                        }
                      />
                    </Table.Cell>
                  )}
                </Table.Row>
              ))}
          </Table>
        </Section>
      ))}
    </Section>
  );
};

export const NukeDisks = (props) => {
  const { act, data } = useBackend<RoundData>();

  return (
    <Section title="Nuclear Disks">
      <Table>
        {data.nuke_disks.map((disk) => (
          <Table.Row key={disk.location_name}>
            <Table.Cell>Nuclear Disk</Table.Cell>
            <Table.Cell>
              {disk.location_name} ({disk.x}, {disk.y}, {disk.z})
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
    </Section>
  );
};
