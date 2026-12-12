import {
  Button,
  LabeledList,
  NoticeBox,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type AsteroidTetherData = {
  anchored: BooleanLike;
  operational: BooleanLike;
  busy: BooleanLike;
  state: number;
  asteroid?: string;
  horizon?: string;
};

const stateNames = ['Unsecured', 'Ready', 'Active', 'Error'];

export const AsteroidTether = (props) => {
  const { act, data } = useBackend<AsteroidTetherData>();
  const active = data.state === 2;

  return (
    <Window theme="hephaestus">
      <Window.Content>
        {!data.anchored && (
          <NoticeBox color="yellow">
            Secure the beacon with a wrench before activation.
          </NoticeBox>
        )}
        <Section title="Gravitational Tether">
          <LabeledList>
            <LabeledList.Item label="Beacon">
              {stateNames[data.state] || 'Unknown'}
            </LabeledList.Item>
            <LabeledList.Item label="Local asteroid">
              {data.asteroid || 'Not acquired'}
            </LabeledList.Item>
            <LabeledList.Item label="Target vessel">
              {data.horizon || 'Not acquired'}
            </LabeledList.Item>
          </LabeledList>
          <Button
            mt={1}
            fluid
            color={active ? 'bad' : 'good'}
            content={active ? 'Disconnect Tether' : 'Acquire Horizon'}
            disabled={!!data.busy || (!active && !data.operational)}
            icon={active ? 'unlink' : 'link'}
            onClick={() => act(active ? 'disconnect' : 'connect')}
          />
        </Section>
      </Window.Content>
    </Window>
  );
};
