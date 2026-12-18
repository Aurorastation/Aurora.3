import { HudSprite, type HudSpriteData } from './HudSprite';
import { type ComponentProps, type ReactNode, useState } from 'react';
import { Icon, ProgressBar } from 'tgui-core/components';
import { useBackend } from '../../backend';
import { focusMap } from '../../focus';
import { IntentKeys } from './IntentKeys';

type Mount = {
  tag: string;
  name?: string;
  ref?: string;
  sprite?: HudSpriteData;
  selected: boolean;
  info?: string;
  percent?: number;
  error?: boolean;
};

export type CockpitData = {
  ref: string;
  name: string;
  charge: number | null;
  power: 'On' | 'Off' | 'Starting';
  diagnostics: string | null;
  healthSprites: Record<string, string>;
  damage: Record<string, number | null>;
  mounts: Mount[];
  busy: boolean;
  locked: boolean;
  hatchLocked: boolean;
  closed: boolean;
  sealed: boolean;
  air: boolean;
  sensors: boolean;
  speakers: boolean;
  maintenance: boolean;
  remote: boolean;
};

type Props = {
  mech?: CockpitData | null;
  children: ReactNode;
  alerts?: number;
  active?: string;
  intents?: ComponentProps<typeof IntentKeys>['choices'];
  onIntent: ComponentProps<typeof IntentKeys>['onSelect'];
};

const conditions = ['Unknown', 'Intact', 'Damaged', 'Severe', 'Destroyed'];

export function Cockpit({ mech, children, alerts, active, intents, onIntent }: Props) {
  const { act } = useBackend();
  const [pilot, setPilot] = useState(false);
  if (!mech) return children;

  const mechRef = mech.ref;
  function command(command: string, params = {}) {
    act('cockpit', { mech: mechRef, command, ...params });
    focusMap();
  }

  function control(id: string, icon: string, label: string, selected?: boolean) {
    return (
      <button type="button" aria-pressed={selected === undefined ? undefined : !!selected}
        onClick={() => command(id)}>
        <Icon name={icon} />{label}
      </button>
    );
  }

  return (
    <>
      <div className="Cockpit__tabs">
        {['Cockpit', 'Pilot'].map((label, n) => (
          <button key={label} type="button" aria-pressed={pilot === !!n}
            onClick={() => { setPilot(!!n); focusMap(); }}>
            <Icon name={n ? 'user' : 'robot'} />{label}
            {!!n && !!alerts && <strong>{alerts}</strong>}
          </button>
        ))}
      </div>
      {pilot ? children : (
        <div className="Cockpit">
          <h2 className="HumanToolbar__heading">{mech.name.charAt(0).toUpperCase() + mech.name.slice(1)}</h2>
          <div className="Cockpit__health">
            <div className="Cockpit__doll" aria-hidden="true">
              <img alt="" src={mech.healthSprites.base} />
              {mech.diagnostics === 'Sensor fault' ? (
                <img alt="" src={mech.healthSprites.error} />
              ) : (
                ['Legs', 'Chassis', 'Head', 'Arms'].map((part) =>
                  mech.damage[part] != null && (
                    <img key={part} alt="" src={mech.healthSprites[part]} data-damage={mech.damage[part]} />
                  )
                )
              )}
            </div>
            {mech.diagnostics ? (
              <strong>Diagnostics<br />{mech.diagnostics}</strong>
            ) : (
              <div className="Cockpit__parts">
                {Object.entries(mech.damage).map(([part, damage]) => (
                  <div key={part} data-damage={damage}>
                    {part}<b>{damage === null ? 'Absent' : conditions[damage]}</b>
                  </div>
                ))}
              </div>
            )}
          </div>
          <div className="HumanToolbar__stamina HumanToolbar__battery">
            <span>Cell charge</span>
            <span>{mech.charge === null ? 'No cell' : mech.charge + '%'}</span>
            <ProgressBar value={(mech.charge ?? 0) / 100} empty data-low={(mech.charge ?? 0) <= 25} />
          </div>
          <div className="Cockpit__keys">
            {control('power', 'power-off', 'Power ' + mech.power, mech.power === 'On')}
            {control('hatch', mech.closed ? 'door-closed' : 'door-open', mech.closed ? 'Open hatch' : 'Close hatch')}
            {control('hatchLock', mech.hatchLocked ? 'lock' : 'lock-open', 'Hatch lock', mech.hatchLocked)}
            {mech.sealed ? control('air', 'wind', 'Aux air', mech.air) : control('radio', 'headset', 'Radio')}
          </div>
          {!!intents?.length && <IntentKeys choices={intents} active={active ?? ''} onSelect={onIntent} />}
          <h3 className="HumanToolbar__heading">Hardpoints</h3>
          <div className="Cockpit__mounts" data-busy={!!mech.busy}>
            {mech.mounts.map((mount) => (
              <button type="button" key={mount.tag} disabled={!mount.ref}
                title={mount.name}
                aria-description={mount.name && 'Shift to examine, Alt or Ctrl for module actions'}
                aria-pressed={!!mount.selected}
                onClick={(event) => command('mount', {
                  tag: mount.tag, module: mount.ref,
                  modifier: event.shiftKey ? 'shift' : event.altKey ? 'alt' : event.ctrlKey ? 'ctrl' : '',
                })}>
                {mount.sprite ? <HudSprite sprite={mount.sprite} /> : <Icon name="minus" />}
                <span>
                  <small>{mount.tag}</small>
                  {mount.name ? mount.name.charAt(0).toUpperCase() + mount.name.slice(1) : 'Empty'}
                  {!!mount.info && <small>{mount.info}</small>}
                  {mount.error ? <strong>Readout fault</strong> : mount.percent !== undefined && (
                    <ProgressBar empty value={mount.percent / 100} data-low={mount.percent === 0} />
                  )}
                </span>
                {!!mount.selected && <Icon name="check" />}
              </button>
            ))}
          </div>
          <div className="Cockpit__keys">
            {control('lock', 'key', 'Gear lock', mech.locked)}
            {mech.mounts.filter((mount) => mount.selected).map((mount) => (
              <button type="button" key={mount.tag} disabled={!!mech.locked}
                title={mount.name}
                aria-label={'Detach ' + mount.name}
                onClick={() => command('mount', { tag: mount.tag, module: mount.ref, detach: true })}>
                <Icon name="unlink" />Detach
              </button>
            ))}
          </div>
          <h3 className="HumanToolbar__heading">Systems</h3>
          <div className="Cockpit__keys">
            {control('sensors', 'satellite-dish', 'Sensors', mech.sensors)}
            {control('speakers', 'bullhorn', 'Speakers', mech.speakers)}
            {!!mech.sealed && control('radio', 'headset', 'Radio')}
            {control('maintenance', 'wrench', 'Maintenance', mech.maintenance)}
            {control('rename', 'pen', 'Rename')}
          </div>
          <div className="Cockpit__exit">
            {control('eject', 'right-from-bracket', mech.remote ? 'Disconnect' : 'Eject')}
          </div>
        </div>
      )}
    </>
  );
}
