import {
  Button,
  LabeledList,
  ProgressBar,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Medicine = {
  name: string;
  amount: number;
};

type Beaker = {
  volume: number;
  max_volume: number;
};

export type MedibotData = {
  on: BooleanLike;
  locked: BooleanLike;
  maintenance_panel: BooleanLike;
  can_configure: BooleanLike;
  patient: string | null;
  bandages: number;
  max_bandages: number;
  ointment: number;
  max_ointment: number;
  splints: number;
  max_splints: number;
  medicines: Medicine[];
  max_medicine: number;
  beaker: Beaker | null;
  heal_threshold: number;
  injection_amount: number;
  use_beaker: BooleanLike;
  declare_treatment: BooleanLike;
  triage_enabled: BooleanLike;
  injection_enabled: BooleanLike;
  bandaging_enabled: BooleanLike;
  splinting_enabled: BooleanLike;
  speech: BooleanLike;
  narrate_treatment: BooleanLike;
  message: string | null;
};

const SupplyBar = (props: { value: number; max: number; unit: string }) => {
  const { value, max, unit } = props;

  return (
    <ProgressBar
      value={value / max}
      ranges={{
        good: [0.5, Infinity],
        average: [0.2, 0.5],
        bad: [-Infinity, 0.2],
      }}
    >
      {Math.round(value)} / {max} {unit}
    </ProgressBar>
  );
};

export const Medibot = (props) => {
  const { act, data } = useBackend<MedibotData>();

  return (
    <Window width={420} height={700}>
      <Window.Content scrollable>
        <Section
          title="Status"
          buttons={
            <Button
              icon="power-off"
              selected={data.on}
              onClick={() => act('power')}
            >
              {data.on ? 'On' : 'Off'}
            </Button>
          }
        >
          <LabeledList>
            <LabeledList.Item label="Current patient">
              {data.patient || 'None'}
            </LabeledList.Item>
            <LabeledList.Item label="Maintenance panel">
              {data.maintenance_panel ? 'Open' : 'Closed'}
            </LabeledList.Item>
            <LabeledList.Item label="Behaviour controls">
              {data.locked ? 'Locked' : 'Unlocked'}
            </LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="First aid">
          <LabeledList>
            <LabeledList.Item label="Gauze">
              <SupplyBar
                value={data.bandages}
                max={data.max_bandages}
                unit="lengths"
              />
            </LabeledList.Item>
            <LabeledList.Item label="Ointment">
              <SupplyBar
                value={data.ointment}
                max={data.max_ointment}
                unit="uses"
              />
            </LabeledList.Item>
            <LabeledList.Item label="Splints">
              <SupplyBar
                value={data.splints}
                max={data.max_splints}
                unit="splints"
              />
            </LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="Medicine">
          <LabeledList>
            {data.medicines.map((medicine) => (
              <LabeledList.Item key={medicine.name} label={medicine.name}>
                <SupplyBar
                  value={medicine.amount}
                  max={data.max_medicine}
                  unit="units"
                />
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>

        <Section
          title="Beaker"
          buttons={
            <>
              <Button
                icon="fill-drip"
                disabled={!data.beaker || !data.can_configure}
                tooltip="Draws any matching medicine from the beaker into storage."
                onClick={() => act('restock')}
              >
                Restock
              </Button>
              <Button
                icon="eject"
                disabled={!data.beaker || data.locked}
                onClick={() => act('eject')}
              >
                Eject
              </Button>
            </>
          }
        >
          {data.beaker
            ? `Loaded: ${Math.round(data.beaker.volume)} / ${data.beaker.max_volume} units`
            : 'None loaded'}
        </Section>

        {data.can_configure ? (
          <Section title="Behaviour">
            <LabeledList>
              <LabeledList.Item label="Bandaging">
                <Button
                  selected={data.bandaging_enabled}
                  tooltip="Dress wounds with gauze, ointment and antiseptic. Off also stops it treating bleeding."
                  onClick={() => act('bandaging')}
                >
                  {data.bandaging_enabled ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Splinting">
                <Button
                  selected={data.splinting_enabled}
                  tooltip="Splint broken arms, legs, hands and feet."
                  onClick={() => act('splinting')}
                >
                  {data.splinting_enabled ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Injections">
                <Button
                  selected={data.injection_enabled}
                  tooltip="Inject medicine to match injuries, from internal stores or the beaker."
                  onClick={() => act('injections')}
                >
                  {data.injection_enabled ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Healing threshold">
                <Button
                  icon="angle-double-left"
                  tooltip="Lower by 10 the damage needed before medicine is given."
                  onClick={() => act('adjust_threshold', { amount: -10 })}
                />
                <Button
                  icon="angle-left"
                  tooltip="Lower by 5 the damage needed before medicine is given."
                  onClick={() => act('adjust_threshold', { amount: -5 })}
                />
                {` ${data.heal_threshold} `}
                <Button
                  icon="angle-right"
                  tooltip="Raise by 5 the damage needed before medicine is given."
                  onClick={() => act('adjust_threshold', { amount: 5 })}
                />
                <Button
                  icon="angle-double-right"
                  tooltip="Raise by 10 the damage needed before medicine is given."
                  onClick={() => act('adjust_threshold', { amount: 10 })}
                />
              </LabeledList.Item>
              <LabeledList.Item label="Injection amount">
                <Button
                  icon="angle-left"
                  tooltip="Give 5 fewer units per injection."
                  onClick={() => act('adjust_injection', { amount: -5 })}
                />
                {` ${data.injection_amount} `}
                <Button
                  icon="angle-right"
                  tooltip="Give 5 more units per injection."
                  onClick={() => act('adjust_injection', { amount: 5 })}
                />
              </LabeledList.Item>
              <LabeledList.Item label="Injection source">
                <Button
                  tooltip="Choose between the stored medicines and whatever is in the loaded beaker."
                  onClick={() => act('use_beaker')}
                >
                  {data.use_beaker
                    ? 'Loaded beaker (when available)'
                    : 'Internal stores'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Triage tagging">
                <Button
                  selected={data.triage_enabled}
                  tooltip="Tag patients by how badly hurt they are. Tags set by people are left alone."
                  onClick={() => act('triage')}
                >
                  {data.triage_enabled ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Treatment report">
                <Button
                  selected={data.declare_treatment}
                  tooltip="Alert medical HUD wearers when treating someone, with their location."
                  onClick={() => act('declare_treatment')}
                >
                  {data.declare_treatment ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Narration">
                <Button
                  selected={data.narrate_treatment}
                  tooltip="Say each treatment aloud. Critical patients are called out either way."
                  onClick={() => act('narrate')}
                >
                  {data.narrate_treatment ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Catchphrase">
                <Button
                  selected={data.speech}
                  tooltip="Now and then say the catchphrase below, at random."
                  onClick={() => act('speaker')}
                >
                  {data.speech ? 'On' : 'Off'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item label="Catchphrase text">
                <Button
                  icon="pen"
                  tooltip="Set the catchphrase. This also turns it on."
                  onClick={() => act('set_message')}
                >
                  {data.message || 'Unset'}
                </Button>
              </LabeledList.Item>
            </LabeledList>
          </Section>
        ) : null}
      </Window.Content>
    </Window>
  );
};
