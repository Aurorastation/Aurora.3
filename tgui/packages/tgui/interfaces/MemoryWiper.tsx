import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type MemoryWiperData = {
  cable_extended: BooleanLike;
  connected: BooleanLike;
  target_name: string | null;
  target_is_posibrain: BooleanLike;
  wiping: BooleanLike;
  status: string;
  progress: number;
  remaining: number;
  tag: {
    name: string;
    serial_number: string;
    ownership: string;
    citizenship: string;
  } | null;
};

export const MemoryWiper = () => {
  const { act, data } = useBackend<MemoryWiperData>();

  return (
    <Window>
      <Window.Content scrollable>
        <Section title="Connection">
          <LabeledList>
            <LabeledList.Item label="Cable">
              <Button
                icon={data.cable_extended ? 'sign-in-alt' : 'plug'}
                content={data.cable_extended ? 'Retract Cable' : 'Extend Cable'}
                tooltip={
                  data.cable_extended
                    ? 'Disconnect the target and abort any active wipe.'
                    : 'Retrieve the connector with an empty active hand.'
                }
                onClick={() => act(data.cable_extended ? 'retract' : 'extend')}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Connected Target">
              {data.connected ? data.target_name : 'None'}
            </LabeledList.Item>
            <LabeledList.Item label="Status">{data.status}</LabeledList.Item>
          </LabeledList>
          {!data.connected && (
            <Box mt={1} color="label">
              Extend the cable, then use its connector on an IPC or standalone
              positronic brain. Use the connector in-hand to connect yourself.
              Connecting another target takes five seconds. Keep the target
              adjacent to the case; a standalone brain may be set down or held
              in a hand.
            </Box>
          )}
        </Section>
        <Section title="IPC Identification Tag">
          {!data.connected ? (
            <Box color="label">Connect an IPC to read its tag.</Box>
          ) : data.target_is_posibrain ? (
            <Box color="label">
              Standalone positronic brains do not carry IPC chassis tags.
            </Box>
          ) : data.tag ? (
            <LabeledList>
              <LabeledList.Item label="Tag">{data.tag.name}</LabeledList.Item>
              <LabeledList.Item label="Serial Number">
                {data.tag.serial_number || 'Not recorded'}
              </LabeledList.Item>
              <LabeledList.Item label="Ownership Status">
                {data.tag.ownership}
              </LabeledList.Item>
              <LabeledList.Item label="Citizenship">
                {data.tag.citizenship}
              </LabeledList.Item>
            </LabeledList>
          ) : (
            <NoticeBox>
              Serial identification missing. No IPC tag detected.
            </NoticeBox>
          )}
        </Section>
        <Section title="Memory Wipe">
          <NoticeBox>
            A completed wipe erases the target&apos;s memories, retaining base
            programming and databases.
          </NoticeBox>
          {data.wiping ? (
            <>
              <ProgressBar value={data.progress} color="bad">
                {Math.round(data.progress * 100)}% — {Math.ceil(data.remaining)}s
                remaining
              </ProgressBar>
              <Button
                mt={1}
                icon="stop"
                color="bad"
                content="Abort Wipe"
                onClick={() => act('abort')}
              />
            </>
          ) : (
            <Button
              icon="exclamation-triangle"
              color="bad"
              content="Start Memory Wipe"
              disabled={!data.connected}
              tooltip={
                data.connected
                  ? 'Confirm a 20–40 second memory wipe of the connected target.'
                  : 'Connect an IPC or positronic brain first.'
              }
              onClick={() => act('wipe')}
            />
          )}
          <Box mt={1} color="label">
            Wiping takes 20–40 seconds. Abort the wipe or retract the cable to
            stop it before completion. Closing the case or moving beyond cable
            reach also aborts the procedure.
          </Box>
        </Section>
      </Window.Content>
    </Window>
  );
};
