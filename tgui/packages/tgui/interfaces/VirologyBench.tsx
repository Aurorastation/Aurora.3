import {
  Button,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  patient?: string;
  screen?: string;
  assay?: string;
  can_dose: BooleanLike;
  test?: 'screen' | 'assay';
  seconds_left: number;
  powered: BooleanLike;
  notice?: string;
};

export function VirologyBench() {
  const { act, data } = useBackend<Data>();
  const {
    patient,
    screen,
    assay,
    can_dose,
    test,
    seconds_left,
    powered,
    notice,
  } = data;

  return (
    <Window width={470} height={390}>
      <Window.Content scrollable>
        {!powered && (
          <NoticeBox danger>The bench has no power or needs service.</NoticeBox>
        )}
        {notice && <NoticeBox>{notice}</NoticeBox>}
        <Section
          title="Sample"
          buttons={
            <Stack>
              <Stack.Item>
                <Button
                  icon="vial"
                  disabled={!powered}
                  onClick={() => act('vial')}
                >
                  Take empty vial
                </Button>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="eject"
                  disabled={!patient}
                  onClick={() => act('eject')}
                >
                  Eject sample
                </Button>
              </Stack.Item>
            </Stack>
          }
        >
          {patient ||
            'Use an empty vial on a patient, then insert the labeled sample.'}
        </Section>
        {test && (
          <NoticeBox info>
            {test === 'screen' ? 'Quick screen' : 'Confirmatory assay'} in
            progress
            {' · '}
            {seconds_left}s remaining
          </NoticeBox>
        )}
        <Section title="Tests">
          <LabeledList>
            <LabeledList.Item label="Quick screen">
              {screen || (
                <Button
                  disabled={!powered || !patient || !!test}
                  onClick={() => act('screen')}
                >
                  Get immediate care guidance · 12s
                </Button>
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Confirmatory assay">
              {assay || (
                <Button
                  disabled={!powered || !patient || !!test}
                  onClick={() => act('assay')}
                >
                  Identify the illness · 30s
                </Button>
              )}
            </LabeledList.Item>
          </LabeledList>
        </Section>
        {!!can_dose && (
          <Button
            icon="prescription-bottle"
            disabled={!powered || !!test}
            onClick={() => act('dose')}
          >
            Prepare matched dose
          </Button>
        )}
      </Window.Content>
    </Window>
  );
}
