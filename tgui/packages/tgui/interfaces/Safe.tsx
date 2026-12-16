import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type SafeData = {
  open: BooleanLike;
  broken: BooleanLike;
  dial: number;
  can_hear: BooleanLike;
  can_hear_clues: BooleanLike;
  enhanced_clues: BooleanLike;
  drill_attached: BooleanLike;
  drill_running: BooleanLike;
  drill_busy: BooleanLike;
  drill_seconds: number;
  used_space?: number;
  max_space: number;
  contents: { name: string; ref: string }[];
};

export const Safe = () => {
  const { act, data } = useBackend<SafeData>();
  const dialDisabled =
    data.open || data.broken || data.drill_attached || data.drill_busy;

  return (
    <Window width={420} height={540}>
      <Window.Content scrollable>
        <Section
          title="Scarborough Arms"
          buttons={
            <Button
              icon={data.open ? 'door-closed' : 'door-open'}
              disabled={data.drill_attached || data.drill_busy}
              onClick={() => act('open')}
            >
              {data.open ? 'Close' : 'Open'}
            </Button>
          }
        >
          {data.broken ? (
            <NoticeBox>The locking mechanism has been drilled open.</NoticeBox>
          ) : (
            <>
              <div className="Safe__dial">
                <div
                  className="Safe__dial-needle"
                  style={{ transform: `rotate(${data.dial}deg)` }}
                />
                <div className="Safe__dial-number">{data.dial}°</div>
              </div>
              <Stack justify="center" mb={1}>
                <Stack.Item>
                  <Button
                    icon="rotate-left"
                    disabled={dialDisabled}
                    onClick={() => act('decrement')}
                  >
                    Turn left 5°
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="rotate-right"
                    disabled={dialDisabled}
                    onClick={() => act('increment')}
                  >
                    Turn right 5°
                  </Button>
                </Stack.Item>
              </Stack>
              {!data.open && !data.drill_attached && (
                <Box color="label" textAlign="center">
                  {!data.can_hear
                    ? 'You cannot hear the tumblers.'
                    : data.enhanced_clues
                      ? 'You can distinguish the mechanisms and faint rubbing near alignment. Watch chat for clues.'
                      : data.can_hear_clues
                        ? 'You are listening to the tumblers. Watch chat for clues.'
                        : 'Hold a stethoscope, or use Listen closely with sensitive hearing.'}
                </Box>
              )}
            </>
          )}
        </Section>

        {(!!data.drill_attached || !!data.drill_busy) && (
          <Section title="Thermal drill">
            {!!data.drill_busy && <NoticeBox>Working on the drill…</NoticeBox>}
            {!!data.drill_attached && (
              <>
                <LabeledList>
                  <LabeledList.Item label="Status">
                    {data.broken
                      ? 'Finished'
                      : data.drill_running
                        ? 'Running'
                        : 'Stopped'}
                  </LabeledList.Item>
                  {!data.broken && (
                    <LabeledList.Item label="Drilling remaining">
                      {data.drill_seconds} seconds
                    </LabeledList.Item>
                  )}
                </LabeledList>
                <Button
                  icon={data.drill_running ? 'stop' : 'play'}
                  disabled={data.drill_busy || data.broken}
                  onClick={() =>
                    act(data.drill_running ? 'stop_drill' : 'start_drill')
                  }
                >
                  {data.drill_running ? 'Stop drill' : 'Start drill'}
                </Button>
                <Button
                  icon="wrench"
                  disabled={data.drill_busy || data.drill_running}
                  onClick={() => act('remove_drill')}
                >
                  Remove drill
                </Button>
              </>
            )}
          </Section>
        )}

        {!!data.open && (
          <Section
            title="Contents"
            buttons={
              <Box color="label">
                {data.used_space} / {data.max_space} capacity
              </Box>
            }
          >
            {data.contents.length === 0 ? (
              <Box color="label">The safe is empty.</Box>
            ) : (
              data.contents.map((item) => (
                <Button
                  key={item.ref}
                  fluid
                  icon="hand"
                  textAlign="left"
                  onClick={() => act('retrieve', { ref: item.ref })}
                >
                  {item.name}
                </Button>
              ))
            )}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
};
