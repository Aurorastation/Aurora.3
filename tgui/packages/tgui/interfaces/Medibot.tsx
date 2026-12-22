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
  chatter: BooleanLike;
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

const ToggleButton = (props: {
  enabled: BooleanLike;
  icon?: string;
  onClick: () => void;
}) => {
  const { enabled, icon, onClick } = props;

  return (
    <Button
      icon={icon}
      selected={enabled}
      color={enabled ? undefined : 'bad'}
      onClick={onClick}
    >
      {enabled ? 'On' : 'Off'}
    </Button>
  );
};

export const Medibot = (props) => {
  const { act, data } = useBackend<MedibotData>();

  return (
    <Window width={420} height={750}>
      <Window.Content scrollable>
        <Section
          title="Status"
          buttons={
            <ToggleButton
              icon="power-off"
              enabled={data.on}
              onClick={() => act('power')}
            />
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
          <LabeledList>
            <LabeledList.Item
              label="Contents"
              tooltip="Restock draws any matching medicine from the beaker into storage."
            >
              {data.beaker
                ? `${Math.round(data.beaker.volume)} / ${data.beaker.max_volume} units`
                : 'None loaded'}
            </LabeledList.Item>
          </LabeledList>
        </Section>

        {data.can_configure ? (
          <Section title="Behaviour">
            <LabeledList>
              <LabeledList.Item
                label="Bandaging"
                tooltip="Dress wounds with gauze, ointment and antiseptic. Off also stops it treating bleeding."
              >
                <ToggleButton
                  enabled={data.bandaging_enabled}
                  onClick={() => act('bandaging')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Splinting"
                tooltip="Splint broken arms, legs, hands and feet."
              >
                <ToggleButton
                  enabled={data.splinting_enabled}
                  onClick={() => act('splinting')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Injections"
                tooltip="Inject medicine to match injuries, from internal stores or the beaker."
              >
                <ToggleButton
                  enabled={data.injection_enabled}
                  onClick={() => act('injections')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Healing threshold"
                tooltip="How much damage a patient needs before medicine is given."
              >
                <Button
                  icon="angle-double-left"
                  onClick={() => act('adjust_threshold', { amount: -10 })}
                />
                <Button
                  icon="angle-left"
                  onClick={() => act('adjust_threshold', { amount: -5 })}
                />
                {` ${data.heal_threshold} `}
                <Button
                  icon="angle-right"
                  onClick={() => act('adjust_threshold', { amount: 5 })}
                />
                <Button
                  icon="angle-double-right"
                  onClick={() => act('adjust_threshold', { amount: 10 })}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Injection amount"
                tooltip="Units of medicine given per injection."
              >
                <Button
                  icon="angle-left"
                  onClick={() => act('adjust_injection', { amount: -5 })}
                />
                {` ${data.injection_amount} `}
                <Button
                  icon="angle-right"
                  onClick={() => act('adjust_injection', { amount: 5 })}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Injection source"
                tooltip="Choose between the stored medicines and whatever is in the loaded beaker."
              >
                <Button onClick={() => act('use_beaker')}>
                  {data.use_beaker
                    ? 'Loaded beaker (when available)'
                    : 'Internal stores'}
                </Button>
              </LabeledList.Item>
              <LabeledList.Item
                label="Triage tagging"
                tooltip="Tag patients by how badly hurt they are. Tags set by people are left alone."
              >
                <ToggleButton
                  enabled={data.triage_enabled}
                  onClick={() => act('triage')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Treatment report"
                tooltip="Report patients and their location on the Medical radio channel. Silent away from the station."
              >
                <ToggleButton
                  enabled={data.declare_treatment}
                  onClick={() => act('declare_treatment')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Narration"
                tooltip="Say each treatment aloud. Critical patients are called out either way."
              >
                <ToggleButton
                  enabled={data.narrate_treatment}
                  onClick={() => act('narrate')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Chatter"
                tooltip="Play recorded voice lines to go with what it is doing."
              >
                <ToggleButton
                  enabled={data.chatter}
                  onClick={() => act('chatter')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Catchphrase"
                tooltip="Now and then say the catchphrase below, at random."
              >
                <ToggleButton
                  enabled={data.speech}
                  onClick={() => act('speaker')}
                />
              </LabeledList.Item>
              <LabeledList.Item
                label="Catchphrase text"
                tooltip="Set the catchphrase. This also turns it on."
              >
                <Button icon="pen" onClick={() => act('set_message')}>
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
