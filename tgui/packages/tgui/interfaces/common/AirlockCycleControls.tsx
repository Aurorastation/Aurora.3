import { Box, Button, Icon, LabeledList } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../../backend';

/** The data every airlock based controller panel sends for the cycle readout and mode. */
export type AirlockCycleData = {
  activity?: string;
  fast_cycle: BooleanLike;
  fault: BooleanLike;
  processing: BooleanLike;
};

/** A status row describing what the airlock is currently doing, with a spinner while it is cycling. */
export const AirlockActivityItem = () => {
  const { data } = useBackend<AirlockCycleData>();

  return (
    <LabeledList.Item
      label="Activity"
      color={data.fault ? 'red' : data.processing ? 'yellow' : 'label'}
    >
      {!!data.processing && <Icon name="spinner" spin mr={1} />}
      {data.activity}
    </LabeledList.Item>
  );
};

/** The Fast/Total buttons that choose how thoroughly the airlock depressurizes. */
export const AirlockCycleModeButtons = () => {
  const { act, data } = useBackend<AirlockCycleData>();

  return (
    <Box>
      <Button
        content="Fast"
        icon="gauge-high"
        tooltip="Prioritizes airlock speed at the expense of some lost air."
        selected={!!data.fast_cycle}
        onClick={() => act('set_fast_cycle', { fast: 1 })}
      />
      <Button
        content="Total"
        icon="wind"
        tooltip="Prioritizes total depressurization and air exchange at the expense of speed."
        selected={!data.fast_cycle}
        onClick={() => act('set_fast_cycle', { fast: 0 })}
      />
    </Box>
  );
};
