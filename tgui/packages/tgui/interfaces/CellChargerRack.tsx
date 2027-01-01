import {
  Box,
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

type Cell = {
  name: string;
  charge: number;
  capacity: number;
  eta: number;
  charging: BooleanLike;
  full: BooleanLike;
  faulty: BooleanLike;
  can_prioritize: BooleanLike;
  ref: string;
};

type ChargeMode = 'sequential' | 'simultaneous';

type CellChargerRackData = {
  cells: Cell[];
  max_cells: number;
  mode: ChargeMode;
  operational: BooleanLike;
  faulty_count: number;
  next_full_eta: number;
  all_cells_eta: number;
};

export const CellChargerRack = (props) => {
  const { act, data } = useBackend<CellChargerRackData>();
  const simultaneous = data.mode === 'simultaneous';

  const summaryEta = (seconds: number) => {
    if (data.cells.length === 0) {
      return 'No cells loaded';
    }
    if (seconds === 0) {
      return data.faulty_count > 0 ? 'Nothing left to charge' : 'Charged';
    }
    return formatEta(seconds, data.operational);
  };

  return (
    <Window>
      <Window.Content scrollable>
        {!data.operational && (
          <NoticeBox danger>The charger is not operational.</NoticeBox>
        )}
        <Section title="Charging">
          <LabeledList>
            <LabeledList.Item label="Mode">
              <Button
                icon="list-ol"
                selected={!simultaneous}
                tooltip="Charge one cell at a time, at full power."
                onClick={() => act('set_mode', { mode: 'sequential' })}
              >
                Sequential
              </Button>
              <Button
                icon="layer-group"
                selected={simultaneous}
                tooltip="Split power between all unfinished cells."
                onClick={() => act('set_mode', { mode: 'simultaneous' })}
              >
                Simultaneous
              </Button>
            </LabeledList.Item>
            <LabeledList.Item
              label={simultaneous ? 'Next Full' : 'Current Cell'}
            >
              {summaryEta(data.next_full_eta)}
            </LabeledList.Item>
            <LabeledList.Item label="All Cells">
              {summaryEta(data.all_cells_eta)}
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section
          title={`Stored Batteries (${data.cells.length}/${data.max_cells})`}
          buttons={
            <>
              <Button
                icon="eject"
                disabled={!data.cells.some((cell) => cell.full)}
                onClick={() => act('eject_charged')}
              >
                Eject Charged
              </Button>
              <Button
                icon="eject"
                disabled={data.cells.length === 0}
                onClick={() => act('eject_all')}
              >
                Eject All
              </Button>
            </>
          }
        >
          {data.cells.length === 0 ? (
            <Box color="label">The rack is empty.</Box>
          ) : (
            <Stack vertical>
              {data.cells.map((cell) => (
                <Stack.Item key={cell.ref}>
                  <Stack align="center">
                    <Stack.Item grow>
                      <ProgressBar
                        value={cell.charge}
                        minValue={0}
                        maxValue={100}
                        ranges={{
                          good: [80, 100],
                          average: [20, 80],
                          bad: [0, 20],
                        }}
                      >
                        {cell.name}: {cell.charge.toFixed(1)}%
                        {cell.charging ? ' (Charging)' : ''}
                      </ProgressBar>
                      <Box color={cell.faulty ? 'bad' : 'label'}>
                        {cell.capacity} J &middot;{' '}
                        {cellStatus(cell, data.operational)}
                      </Box>
                    </Stack.Item>
                    {!simultaneous && (
                      <Stack.Item>
                        <Button
                          icon="arrow-up"
                          tooltip="Charge this one next"
                          disabled={!cell.can_prioritize}
                          onClick={() => act('prioritize', { ref: cell.ref })}
                        />
                      </Stack.Item>
                    )}
                    <Stack.Item>
                      <Button
                        icon="eject"
                        onClick={() => act('eject', { ref: cell.ref })}
                      >
                        Eject
                      </Button>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
              ))}
            </Stack>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};

const cellStatus = (cell: Cell, operational: BooleanLike) => {
  if (cell.full) {
    return 'Charged';
  }
  if (cell.faulty) {
    return 'Not accepting charge';
  }
  return operational
    ? `Full in ${formatDuration(cell.eta)}`
    : formatEta(cell.eta, operational);
};

const formatEta = (seconds: number, operational: BooleanLike) => {
  const duration = formatDuration(seconds);
  return operational ? duration : `Paused (${duration} remaining)`;
};

const formatDuration = (totalSeconds: number) => {
  const seconds = Math.max(0, Math.ceil(totalSeconds));
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const remainingSeconds = seconds % 60;

  if (hours > 0) {
    return `${hours}:${minutes.toString().padStart(2, '0')}:${remainingSeconds
      .toString()
      .padStart(2, '0')}`;
  }
  if (minutes > 0) {
    return `${minutes}:${remainingSeconds.toString().padStart(2, '0')}`;
  }
  return `${remainingSeconds}s`;
};
