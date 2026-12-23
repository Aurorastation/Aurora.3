import { HudSprite, type HudSpriteData } from './HumanToolbar/HudSprite';
import { useItemActions } from './EquipmentMenu/ItemActions';
import { allIntents, IntentKeys } from './HumanToolbar/IntentKeys';
import {
  type DragEvent,
  type KeyboardEvent,
  type MouseEvent,
  type ReactNode,
  useEffect,
  useRef,
  useState,
} from 'react';
import { Button, Icon, ProgressBar } from 'tgui-core/components';
import { useBackend } from '../backend';
import { TargetingDoll, picturePoint, type HealthPart } from './HumanToolbar/TargetingDoll';
import { focusMap } from '../focus';
import { Cockpit, type CockpitData } from './HumanToolbar/Cockpit';
import { Pane } from '../layouts';
import { HudIcon, type HudIconName } from './HumanToolbar/HudIcon';
import {
  BackgroundSettingsMenu,
  SidebarBackground,
  type BackgroundArea,
  useSidebarBackgrounds,
  useSidebarPreferences,
} from './HumanToolbar/SidebarBackgrounds';
import { getActiveStatuses, StatusChips, statusBounds, type ToolbarStatus } from './HumanToolbarStatus';
import type { Pocket } from './EquipmentMenu';

type Control = {
  commands?: string[];
  name: string;
  state: string;
  slot?: number;
  side?: 'left' | 'right' | 'tail';
  condition?: string;
  restricted?: boolean;
  item?: string;
  grabbedItem?: string;
  itemRef?: string;
  sprite?: HudSpriteData;
  indicator?: 'softcrit' | 'hardcrit' | 'numb';
  bleedingZones?: string[];
  fractureZones?: string[];
};
type StorageShortcut = {
  commands?: string[];
  heldRef?: string;
  ref: string;
  name: string;
  slot: string;
  sprite: HudSpriteData | null;
};
type PowerGroup = 'spells' | 'abilities' | 'psionics' | 'technomancer';
type ItemAction = {
  ref: string;
  name: string;
  item: string;
  sprite?: HudSpriteData;
  active: boolean | number;
  status?: { label: string; color: string; dim: boolean | number } | null;
  available: boolean | number;
};
type Power = {
  ref: string;
  name: string;
  group: PowerGroup;
  sprite?: HudSpriteData;
  charge?: number;
  slot?: number;
  side?: 'left' | 'right' | 'tail';
  condition?: string;
  restricted?: boolean;
  silenced?: boolean | number;
};
type Powers = {
  abilities: Power[];
  psi?: { stamina: number; maxStamina: number; suppressed: boolean | number };
  vampire?: {
    blood: number;
    maxBlood: number;
    frenzy: number;
    frenzied: boolean | number;
    draining: boolean | number;
  };
  technomancer?: { energy: number; maxEnergy: number; instability: number };
};
type Data = {
  cockpit?: CockpitData | null;

  storage: StorageShortcut[];
  pockets: Pocket[];
  gunActions: { key: string; label: string; sprite: string; gunRef: string }[];
  buttons: Record<string, Control>;
  openBelow?: number | boolean;
  eyesClosed: number | boolean | null;
  pullingPunches: number | boolean;
  preparedManeuver?: { name: string; icon: string } | null;

  sprites: Record<string, string>;
  healthParts?: HealthPart[];
  handOverlays: Record<string, string>;
  zone: string;
  zoneMap: (string | null)[][];
  hands: string[];
  morale?: number | null;
  stamina: number;
  activeIntent?: string;
  batteryCharge?: number | null;
  bloodLoss?: 'normal' | 'low' | 'critical' | null;
  statuses?: ToolbarStatus[];
  itemActions?: ItemAction[];
  powers?: Powers | null;
};

const powerGroups = [
  { id: 'spells', name: 'Spells', icon: 'wand-sparkles' },
  { id: 'abilities', name: 'Special Abilities', icon: 'star' },
  { id: 'psionics', name: 'Psionics', icon: 'brain' },
  { id: 'technomancer', name: 'Technomancer', icon: 'bolt' },
] as const;

function PowerMeter(props: {
  name: string;
  value: number;
  max: number;
  readout: string | number;
  alert?: boolean;
  tone?: 'amber';
  onClick?: () => void;
}) {
  const { name, value, max, readout, alert, tone, onClick } = props;
  const label = (
    <>
      <span>{name}</span>
      <strong>{readout}</strong>
    </>
  );
  return (
    <div
      className="HumanToolbar__powerMeter"
      data-alert={!!alert}
      data-tone={tone}
    >
      {onClick ? (
        <button type="button" onClick={onClick}>
          {label}
        </button>
      ) : (
        <div>{label}</div>
      )}
      <progress aria-label={name} value={Math.min(value, max)} max={max} />
    </div>
  );
}

function CollapsibleSection({
  children,
  className,
  title,
}: {
  children: ReactNode;
  className?: string;
  title: string;
}) {
  return (
    <details
      className={className ? `HumanToolbar__collapsible ${className}` : 'HumanToolbar__collapsible'}
      open
    >
      <summary className="HumanToolbar__heading">{title}</summary>
      {children}
    </details>
  );
}

function PowerScrollArea({ children }: { children: ReactNode }) {
  const viewportRef = useRef<HTMLDivElement>(null);
  const contentRef = useRef<HTMLDivElement>(null);
  const [overflowing, setOverflowing] = useState(false);

  useEffect(() => {
    const viewport = viewportRef.current;
    const content = contentRef.current;
    if (!viewport || !content) return;

    const updateOverflow = () => {
      setOverflowing(viewport.scrollHeight > viewport.clientHeight);
    };

    updateOverflow();
    const observer = new ResizeObserver(updateOverflow);
    observer.observe(viewport);
    observer.observe(content);
    return () => observer.disconnect();
  }, []);

  return (
    <div
      className="HumanToolbar__powersScroll"
      data-overflowing={overflowing}
      ref={viewportRef}
    >
      <div className="HumanToolbar__powers" ref={contentRef}>
        {children}
      </div>
    </div>
  );
}

function ItemActionSection({
  title,
  entries,
}: {
  title: string;
  entries: ItemAction[];
}) {
  const { act } = useBackend<Data>();
  if (!entries.length) return null;

  return (
    <CollapsibleSection title={title}>
      <ul className="HumanToolbar__powerList HumanToolbar__spriteButtonList">
        {entries.map(({ ref, name, item, sprite, available, active, status }) => (
          <li key={ref} title={item}>
            <button
              type="button"
              aria-label={`${name} \u00b7 ${item}`}
              disabled={!available}
              data-active={!!active}
              data-dim={!!status?.dim}
              onClick={(event) => {
                act('useItemAction', { ref });
                if (event.detail) focusMap();
              }}
            >
              {sprite ? (
                <HudSprite sprite={sprite} />
              ) : (
                <Icon name="cube" />
              )}
              {status && (
                <span className="HumanToolbar__actionStatus" style={{ color: status.color }}>
                  {status.label}
                </span>
              )}
            </button>
          </li>
        ))}
      </ul>
    </CollapsibleSection>
  );
}

function PowerPanel({
  itemActions = [],
  powers,
}: {
  itemActions?: ItemAction[];
  powers?: Powers | null;
}) {
  const { act } = useBackend<Data>();
  const { abilities = [], psi, vampire, technomancer } = powers ?? {};
  const draggedPower = useRef<string | null>(null);

  function vampireControl(control: 'blood' | 'frenzy' | 'drain') {
    act('vampireControl', { control });
    focusMap();
  }

  return (
    <PowerScrollArea>
      <ItemActionSection title="Action Items" entries={itemActions} />
      {powerGroups.map(({ id, name, icon }) => {
        const spriteOnly = id === 'psionics';
        const entries = abilities.filter((power) => power.group === id);
        if (
          !entries.length &&
          !(id === 'psionics' && psi) &&
          !(id === 'technomancer' && technomancer)
        ) {
          return null;
        }
        return (
          <CollapsibleSection key={id} title={name}>
            {id === 'psionics' && psi && (
              <div className="HumanToolbar__powerReadouts">
                <PowerMeter
                  name="Psi stamina"
                  value={psi.stamina}
                  max={psi.maxStamina}
                  readout={
                    psi.suppressed
                      ? 'Suppressed'
                      : `${psi.stamina} / ${psi.maxStamina}`
                  }
                  alert={!!psi.suppressed}
                />
                <button
                  type="button"
                  className="HumanToolbar__powerAction"
                  onClick={() => act('openPsionicShop')}
                >
                  <Icon name="shop" /> Psionic Point Shop
                </button>
              </div>
            )}
            {id === 'technomancer' && technomancer && (
              <div className="HumanToolbar__powerReadouts">
                <PowerMeter
                  name="Energy"
                  value={technomancer.energy}
                  max={technomancer.maxEnergy}
                  readout={`${technomancer.energy} / ${technomancer.maxEnergy}`}
                />
                <PowerMeter
                  name="Instability"
                  value={technomancer.instability}
                  max={200}
                  readout={technomancer.instability}
                  alert={technomancer.instability >= 50}
                  tone="amber"
                />
              </div>
            )}
            {!!entries.length && (
              <ul
                className={
                  spriteOnly
                    ? 'HumanToolbar__powerList HumanToolbar__spriteButtonList'
                    : 'HumanToolbar__powerList'
                }
              >
                {entries.map(({ ref, name, sprite, charge, slot, silenced }) => (
                  <li key={ref}>
                    <button
                      type="button"
                      aria-label={spriteOnly ? name : undefined}
                      data-silenced={!!silenced}
                      draggable={!!slot}
                      onDragStart={(event) => {
                        if (slot) {
                          draggedPower.current = ref;
                          event.dataTransfer.setData('text/plain', name);
                        }
                      }}
                      onDragEnd={() => {
                        draggedPower.current = null;
                      }}
                      onDragOver={(event) => {
                        if (slot && draggedPower.current && draggedPower.current !== ref) {
                          event.preventDefault();
                        }
                      }}
                      onDrop={(event) => {
                        event.preventDefault();
                        if (slot && draggedPower.current && draggedPower.current !== ref) {
                          act('movePower', { ref: draggedPower.current, target: ref });
                          focusMap();
                        }
                        draggedPower.current = null;
                      }}
                      title={
                        silenced
                          ? `${name} \u00b7 Silenced`
                          : charge == null
                            ? name
                            : `${name} \u00b7 ${Math.round(charge * 100)}% charged`
                      }
                      onClick={(event) => {
                        act('usePower', { ref, shift: event.shiftKey });
                        if (event.detail) focusMap();
                      }}
                    >
                      {sprite ? (
                        <HudSprite sprite={sprite} />
                      ) : (
                        <Icon name={icon} />
                      )}
                      {!spriteOnly && <span>{name}</span>}
                      {charge != null && (
                        <progress aria-label={`${name} charge`} value={charge} max={1} />
                      )}
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </CollapsibleSection>
        );
      })}
      {vampire && (
        <CollapsibleSection title="Vampire">
          <div className="HumanToolbar__powerReadouts">
            <PowerMeter
              name="Usable blood"
              value={vampire.blood}
              max={vampire.maxBlood}
              readout={`${vampire.blood}u`}
              onClick={() => vampireControl('blood')}
            />
            <PowerMeter
              name="Frenzy"
              value={vampire.frenzy}
              max={120}
              readout={vampire.frenzied ? `Frenzied \u00b7 ${vampire.frenzy}` : vampire.frenzy}
              alert={vampire.frenzy >= 80 || !!vampire.frenzied}
              onClick={() => vampireControl('frenzy')}
            />
            <button
              type="button"
              className="HumanToolbar__powerAction"
              aria-pressed={!!vampire.draining}
              onClick={() => vampireControl('drain')}
            >
              <Icon name="teeth" /> {vampire.draining ? 'Stop draining' : 'Drain blood'}
            </button>
          </div>
        </CollapsibleSection>
      )}
    </PowerScrollArea>
  );
}

const captions: Record<string, string> = {
  equipment: 'Equipment',
  'left hand': 'Left Hand',
  'right hand': 'Right Hand',
  'allow movement': 'Move',
  'allow item use': 'Items',
  'allow radio use': 'Radio',
};
const healthBadges = {
  softcrit: { text: 'Trauma', title: 'Severe trauma' },
  hardcrit: { text: 'Critical', title: 'Critical condition' },
  numb: { text: 'Numb', title: 'Pain is suppressed' },
};
const sustenance = {
  nutrition: {
    icon: 'hunger',
    label: 'Hunger',
    levels: ['Overfull', 'Fed', 'Peckish', 'Hungry', 'Very hungry', 'Starving'],
  },
  thirst: {
    icon: 'thirst',
    label: 'Thirst',
    levels: [
      'Overhydrated',
      'Hydrated',
      'A little thirsty',
      'Thirsty',
      'Very thirsty',
      'Dehydrated',
    ],
  },
  charge: {
    icon: 'batteryFull',
    label: 'Charge',
    levels: [
      'Fully charged',
      'Charged',
      'Partially charged',
      'Low charge',
      'Very low charge',
      'Almost empty',
    ],
  },
} as const;
const batteryIcons = [
  'batteryEmpty',
  'batteryQuarter',
  'batteryHalf',
  'batteryThreeQuarters',
  'batteryFull',
] as const;

function batteryIcon(percentage: number): HudIconName {
  const level = Math.ceil(Math.min(100, Math.max(0, percentage)) / 25);
  return batteryIcons[level] ?? 'batteryEmpty';
}

const sustenanceKeys = ['nutrition', 'thirst'] as const;
const sustenanceColors = [
  'info',
  'idle',
  'caution',
  'warning',
  'danger',
  'danger',
];

function warningTone(level: number) {
  return Math.abs(level) >= 2 ? 'danger' : level ? 'warning' : 'idle';
}

export function HumanToolbar() {
  const { act, data } = useBackend<Data>();
  const backgrounds = useSidebarBackgrounds();
  const preferences = useSidebarPreferences(act);
  const { buttons, sprites } = data;
  const actions = useItemActions(JSON.stringify([
    data.hands?.map((key) => buttons[key]?.itemRef),
    data.pockets?.map((p) => p.itemRef),
    data.storage?.map((s) => s.ref),
  ]));
  const pockets = data.pockets?.filter((p) => !preferences.hidePockets || p.key === 'headtails');
  const activeStatuses = getActiveStatuses(data.statuses);
  const healthIndicator = buttons.health?.indicator;
  const healthBadge = healthIndicator && healthBadges[healthIndicator];
  const internalsOn = buttons.internal?.state === 'internal1';
  const running = buttons.mov_intent?.state === 'running';
  const movementMode = running ? 'Running' : 'Walking';
  const morale = data.morale;
  const maneuver = data.preparedManeuver;
  const maneuverLabel = maneuver
    ? `Select a maneuver \u00b7 ${maneuver.name} prepared`
    : 'Select a maneuver';
  const upHint = buttons['up hint'];
  const openAbove = upHint?.state === 'uphint1';
  const lookUpLabel = openAbove ? 'Look Up \u00b7 Open air above' : 'Look Up';
  const lookDownLabel = data.openBelow ? 'Look Down \u00b7 Open air below' : 'Look Down';
  const eyeAction = data.eyesClosed ? 'Open Eyes' : 'Close Eyes';
  const dragged = useRef<{ key: string; itemRef: string } | null>(null);
  const [dragOver, setDragOver] = useState('');
  useEffect(() => {
    act('mounted');
    if (Byond.IS_BYOND) {
      // The toolbar can open after chat has already applied the saved theme.
      Byond.winget('hud_chat', 'background-color').then((background) => {
        const root = document.documentElement;
        if (!root.dataset.sidebarTheme && typeof background === 'string') {
          root.dataset.sidebarTheme =
            background.toLowerCase() === '#eeeeee' ? 'light' : 'dark';
        }
      });
    }
  }, []);

  function press(
    key: string,
    ev: MouseEvent<HTMLElement> | KeyboardEvent<HTMLElement>,
  ) {
    const mouse = 'button' in ev ? ev : null;
    if (ev.type === 'auxclick' && mouse?.button !== 1) return;
    const control = buttons[key];
    if (!control) return;
    const tab = ev.currentTarget.querySelector('.HumanToolbar__handTab');
    const { x, y } = mouse ? picturePoint(mouse) : { x: 16, y: 18 };
    const onTab = !!tab?.contains(ev.target as Node);
    const hand = !!control.side;
    act('press', {
      key,
      itemRef: control.itemRef,
      itemClick: !!control.item && (!hand || !onTab),
      x: String(x),
      y: String(y),
      button: mouse?.button === 1 ? 'middle' : 'left',
      shift: ev.shiftKey,
      ctrl: ev.ctrlKey,
      alt: ev.altKey,
    });
    focusMap();
  }

  function selectTarget({ x, y }: { x: number; y: number }) {
    act('press', {
      key: 'damage zone',
      x: String(x),
      y: String(y),
      button: 'left',
    });
  }

  function vital(
    key: string,
    icon: HudIconName,
    label: string,
    value: string,
    tone: string,
    inspect?: () => void,
  ) {
    if (!inspect && !buttons[key]) return null;
    return (
      <button
        type="button"
        key={key}
        className="HumanToolbar__vitalButton"
        data-vital={key}
        data-status={tone}
        aria-label={`${label} \u00b7 ${value}`}
        title={`${label} \u00b7 ${value}`}
        onClick={(event) => {
          if (inspect) {
            inspect();
            if (event.detail) focusMap();
          } else {
            press(key, event);
          }
        }}
      >
        <HudIcon name={icon} />
      </button>
    );
  }

  function sidebarBackground(area: BackgroundArea) {
    return (
      <SidebarBackground
        area={area}
        settings={backgrounds.settings[area]}
        light={backgrounds.light}
      />
    );
  }

  function healthReadouts() {
    const pressure = Number(buttons.pressure?.state.slice('pressure'.length));
    const temperature = Number(
      buttons['body temperature']?.state.slice('temp'.length),
    );
    const temperatureIcon =
      temperature < 0
        ? 'temperatureCold'
        : temperature > 0
          ? 'temperatureHot'
          : 'temperatureNormal';
    const noAir = buttons.oxygen?.state === 'oxy1';
    const toxins = buttons.toxin?.state === 'tox1';
    const paralyzed = buttons.paralysis?.state === 'paralysis1';
    const sustenanceReadings = sustenanceKeys.flatMap((key) => {
      const state = buttons[key]?.state;
      if (!state) return [];
      const kind = state.startsWith('charge') ? 'charge' : key;
      const { icon, label, levels } = sustenance[kind];
      const level = Number(state.slice(-1));
      return [
        {
          key,
          icon:
            kind === 'charge'
              ? batteryIcon(data.batteryCharge ?? 100 - level * 20)
              : icon,
          label,
          value: levels[level] ?? 'Unknown',
          tone: kind === 'charge' && level === 0
            ? 'active'
            : (sustenanceColors[level] ?? 'idle'),
        },
      ];
    });
    return (
      <div className="HumanToolbar__condition">
        {(buttons.health || buttons['damage zone']) && sidebarBackground('health')}
        <TargetingDoll zone={data.zone} zoneMap={data.zoneMap} parts={buttons.health?.sprite ? data.healthParts : undefined}
          sprite={typeof buttons.health?.sprite === 'string' ? buttons.health.sprite : undefined} target={!!buttons['damage zone']} fallbackSprite={sprites[buttons['damage zone']?.state]}
          bleedingZones={buttons.health?.bleedingZones} fractureZones={buttons.health?.fractureZones} selectTarget={selectTarget} />
        {sustenanceReadings.map(({ key, icon, label, value, tone }) =>
          vital(key, icon, label, value, tone),
        )}
        {data.bloodLoss && vital(
          'blood loss',
          'bloodBag',
          'Blood Loss',
          data.bloodLoss === 'critical' ? 'Critical' : data.bloodLoss === 'low' ? 'Low' : 'Normal',
          data.bloodLoss === 'critical' ? 'danger' : data.bloodLoss === 'low' ? 'warning' : 'idle',
          () => act('checkBloodLoss'),
        )}
        {vital(
          'oxygen',
          'breathing',
          'Breathing',
          noAir ? 'No air' : 'Normal',
          noAir ? 'critical' : 'idle',
        )}
        {vital(
          'toxin',
          'toxins',
          'Toxins',
          toxins ? 'Detected' : 'Clear',
          toxins ? 'danger' : 'idle',
        )}
        {vital(
          'pressure',
          'pressure',
          'Air pressure',
          pressure ? (pressure < 0 ? 'Low' : 'High') : 'Normal',
          warningTone(pressure),
        )}
        {vital(
          'body temperature',
          temperatureIcon,
          'Body temp',
          temperature ? (temperature < 0 ? 'Cold' : 'Hot') : 'Normal',
          warningTone(temperature),
        )}
        {vital(
          'paralysis',
          'paralysis',
          'Paralysis',
          paralyzed ? 'Cannot move' : 'None',
          paralyzed ? 'danger' : 'idle',
        )}
        {morale != null && (
          <button
            type="button"
            className="HumanToolbar__morale"
            data-tone={morale > 0 ? 'positive' : morale < 0 ? 'negative' : 'neutral'}
            aria-label={`Morale: ${morale}%`}
            title={`Morale: ${morale}%. Click for modifiers.`}
            onClick={(event) => {
              act('morale');
              if (event.detail) focusMap();
            }}
          >
            <span className="HumanToolbar__moraleTrack" aria-hidden="true">
              <span style={{ width: `${Math.abs(morale) / 2}%` }} />
            </span>
          </button>
        )}
      </div>
    );
  }

  function drop(key: string, ev: DragEvent) {
    ev.preventDefault();
    if (dragged.current && dragged.current.key !== key) {
      act('drag', {
        ...dragged.current,
        target: key,
        targetRef: buttons[key].itemRef,
      });
    }
    dragged.current = null;
    setDragOver('');
    focusMap();
  }

  function button(key: string) {
    const control = buttons[key];
    if (!control) return null;
    const { state, item, itemRef, sprite } = control;
    const { side, condition } = control;
    const active =
      (!!side && state.endsWith('_active')) ||
      (key.startsWith('allow ') && state.endsWith('1'));
    const caption = captions[key] || control.name;
    const heldName = control.grabbedItem ? `Grab: ${control.grabbedItem}` : item;
    const title = side ? (control.grabbedItem || item || caption) : control.name;
    return (
      <button
        type="button"
        key={key}
        className="HumanToolbar__tile"
        title={title}
        aria-label={side ? [caption, heldName || 'Empty'].join(', ') : title}
        aria-pressed={side ? active : undefined}
        data-hand={side ?? undefined}
        data-grabbing={!!control.grabbedItem}
        data-active={active}
        data-over={dragOver === key}
        draggable={!!itemRef}
        onDragStart={(ev) => {
          if (itemRef) {
            dragged.current = { key, itemRef };
            ev.dataTransfer.setData('text/plain', key);
          }
        }}
        onDragEnd={() => {
          dragged.current = null;
          setDragOver('');
        }}
        onDragOver={(ev) => {
          if (dragged.current && (control.slot || key === 'equipment')) {
            ev.preventDefault();
            setDragOver(key);
          }
        }}
        onDragLeave={() => setDragOver('')}
        onDrop={(ev) => drop(key, ev)}
        onClick={(ev) => press(key, ev)}
        onAuxClick={(ev) => press(key, ev)}
        onContextMenu={(ev) => {
          if (!itemRef) return;
          const params = { key, itemRef, x: '16', y: '16' };
          actions.show(ev, [
            ['Use', () => act('press', { ...params, itemClick: true })],
            ['Select hand', () => act('press', params)],
          ], control.commands, (command) => act('itemCommand', { key, itemRef, command }));
        }}
      >
        {side ? (
          <span className="HumanToolbar__handTab" aria-hidden="true">
            {side === 'tail' ? (
              <Icon name="t" />
            ) : (
              <HudIcon name={side === 'left' ? 'leftHandMarker' : 'rightHandMarker'} />
            )}
          </span>
        ) : (
          <span className="HumanToolbar__caption">{caption}</span>
        )}
        {side && (
          <span className="HumanToolbar__picture">
            {sprite && <HudSprite sprite={sprite} />}
            {!item && !condition?.endsWith('_removed') && (
              <HudIcon
                name="emptyHand"
                className="HumanToolbar__handPlaceholder"
              />
            )}
            {condition && (
              <img src={data.handOverlays[condition]} alt="" draggable={false} />
            )}
          </span>
        )}
      </button>
    );
  }

  const hands: string[] = [];
  const smallGrips: string[] = [];
  for (const key of data.hands ?? []) {
    const grip = buttons[key];
    if (!grip) continue;
    if (grip.side === 'tail' || grip.restricted) {
      smallGrips.push(key);
    } else {
      hands.push(key);
    }
  }

  function handSlot(key: string) {
    const hand = buttons[key];
    if (!hand) return null;
    const active = hand.state.endsWith('_active');
    const actions = data.gunActions?.filter(
      ({ gunRef }) => gunRef === hand.itemRef,
    );
    return (
      <div key={key} className="HumanToolbar__handSlot">
        {button(key)}
        {!!actions?.length && (
          <div
            className="HumanToolbar__gunActions"
            role="group"
            aria-label="Held gun controls"
          >
            {actions.map(({ key, label, sprite, gunRef }) => (
              <button
                key={key}
                type="button"
                title={active ? label : `${label} \u00b7 Select this hand to use`}
                aria-label={label}
                disabled={!active}
                onClick={(event) => {
                  act('gunAction', { key, gunRef });
                  if (event.detail) focusMap();
                }}
              >
                <HudSprite sprite={sprite} />
              </button>
            ))}
          </div>
        )}
      </div>
    );
  }

  return (
    <Pane>
      <Pane.Content fitted className="HumanToolbar">
        {actions.popup}
        <Cockpit key={data.cockpit?.ref} mech={data.cockpit} active={data.activeIntent} intents={allIntents.filter((intent) => buttons[intent])} onIntent={press} alerts={activeStatuses.length}>
        <div className="HumanToolbar__upper">
          <div className="HumanToolbar__healthRow" data-right={preferences.right}>
            <section
              className="HumanToolbar__vitals"
              aria-label="Health and vital controls"
            >
              <h2 className="HumanToolbar__heading">
                Health
                {healthBadge && (
                  <span
                    className="HumanToolbar__healthBadge"
                    data-indicator={healthIndicator}
                    title={healthBadge.title}
                  >
                    {healthBadge.text}
                  </span>
                )}
              </h2>
              {healthReadouts()}
            </section>
            <section
              className="HumanToolbar__statusSummary"
              aria-label="Status"
              aria-live="polite"
              onPointerEnter={(event) => {
                if (activeStatuses.length) {
                  act('showStatuses', statusBounds(event.currentTarget));
                }
              }}
              onPointerLeave={() => {
                if (activeStatuses.length) act('leaveStatuses');
              }}
              onFocus={(event) => {
                if (!event.currentTarget.contains(event.relatedTarget)) {
                  act('showStatuses', statusBounds(event.currentTarget));
                }
              }}
              onBlur={(event) => {
                if (!event.currentTarget.contains(event.relatedTarget)) {
                  act('leaveStatuses');
                }
              }}
              onKeyDown={(event) => {
                if (event.key === 'Escape') {
                  act('dismissStatuses');
                  focusMap();
                }
              }}
            >
              <h2 className="HumanToolbar__heading HumanToolbar__statusHeading">Status</h2>
              <div className="HumanToolbar__statusPanel">
                {sidebarBackground('status')}
                {activeStatuses.length > 0 && (
                  <StatusChips
                    statuses={activeStatuses}
                    onPress={(ref) => {
                      act('pressStatus', { ref });
                      focusMap();
                    }}
                  />
                )}
              </div>
            </section>
          </div>
          {(buttons.internal ||
            upHint ||
            data.eyesClosed != null ||
            data.pullingPunches != null) && (
            <section aria-label="Actions">
              <div className="HumanToolbar__actionButtons">
                {buttons.internal && (
                  <Button
                    {...{
                      role: 'button',
                      title: internalsOn ? 'Turn off Internals' : 'Activate Internals',
                    }}
                    color="transparent"
                    selected={internalsOn}
                    aria-label="Internals"
                    aria-pressed={internalsOn}
                    onClick={(event) => press('internal', event)}
                  >
                    <HudIcon name="internals" />
                  </Button>
                )}
                {upHint && (
                  <Button
                    {...{ title: lookUpLabel }}
                    aria-label={lookUpLabel}
                    color="transparent"
                    icon="arrow-up"
                    selected={openAbove}
                    onClick={(event) => press('up hint', event)}
                  />
                )}
                <Button
                  {...{ title: lookDownLabel }}
                  aria-label={lookDownLabel}
                  color="transparent"
                  icon="arrow-down"
                  selected={!!data.openBelow}
                  onClick={() => { act('lookDown'); focusMap(); }}
                />
                <Button
                  {...{ title: 'Drop active item or release grab' }}
                  aria-label="Drop"
                  color="transparent"
                  icon="hand-holding"
                  onClick={() => { act('drop'); focusMap(); }}
                />
                {data.eyesClosed != null && (
                  <Button
                    {...{ role: 'button', title: eyeAction }}
                    color="transparent"
                    selected={data.eyesClosed}
                    aria-label={eyeAction}
                    onClick={(event) => {
                      act('toggleEyes');
                      if (event.detail) focusMap();
                    }}
                  >
                    <HudIcon name={data.eyesClosed ? 'eyesClosed' : 'eyesOpen'} />
                  </Button>
                )}
                {data.pullingPunches != null && (
                  <Button
                    {...{
                      role: 'button',
                      title: `Pull Punches \u00b7 ${data.pullingPunches ? 'On' : 'Off'}`,
                    }}
                    color="transparent"
                    selected={data.pullingPunches}
                    aria-label="Pull Punches"
                    aria-pressed={!!data.pullingPunches}
                    onClick={(event) => {
                      act('togglePullPunches');
                      if (event.detail) focusMap();
                    }}
                  >
                    <Icon name="feather" />
                  </Button>
                )}
              </div>
            </section>
          )}
          <section
            className="HumanToolbar__controls"
            aria-label="Movement"
          >
            <div className="HumanToolbar__stamina">
              <span>{data.batteryCharge == null ? 'Stamina' : 'Battery ' + data.batteryCharge + '%'}</span>
              <ProgressBar
                {...{ role: 'progressbar' }}
                aria-label={data.batteryCharge == null ? 'Stamina' : 'Battery'}
                aria-valuenow={data.batteryCharge ?? Math.round(data.stamina * 100)}
                data-low={data.batteryCharge != null && data.batteryCharge <= 20}
                value={data.batteryCharge == null ? data.stamina : data.batteryCharge / 100}
                empty
              />
              <Button
                {...{ role: 'button', title: 'Resist' }}
                color="transparent"
                compact
                aria-label="Resist"
                onClick={(event) => {
                  act('resist');
                  if (event.detail) focusMap();
                }}
              >
                <Icon name="person-burst" />
              </Button>
              <Button
                {...{ role: 'button', title: maneuverLabel }}
                color="transparent"
                compact
                selected={!!maneuver}
                aria-label={maneuverLabel}
                onClick={() => act('prepareManeuver')}
              >
                {maneuver?.icon === 'boot' ? (
                  <HudIcon name="boot" />
                ) : (
                  <Icon name={maneuver?.icon ?? 'compass'} />
                )}
              </Button>
              {buttons.mov_intent && (
                <Button
                  {...{
                    role: 'button',
                    title: `${movementMode} \u00b7 Click to switch modes. Alt-click for walk speed.`,
                  }}
                  color="transparent"
                  compact
                  selected={running}
                  aria-label={`Movement mode: ${movementMode}`}
                  aria-pressed={running}
                  onClick={(ev) => press('mov_intent', ev)}
                >
                  <HudIcon name={running ? 'running' : 'walking'} />
                </Button>
              )}
            </div>
            <div className="HumanToolbar__permissions">
              {['allow movement', 'allow item use', 'allow radio use'].map(
                (key) => button(key),
              )}
            </div>
          </section>
          <section className="HumanToolbar__loadout" aria-label="Hands and intent">
            {!!hands.length && (
              <div className="HumanToolbar__hands">
                {sidebarBackground('hands')}
                {hands.map(handSlot)}
              </div>
            )}
            {!!smallGrips.length && (
              <div className="HumanToolbar__smallGrips">
                {smallGrips.map(handSlot)}
              </div>
            )}
            {buttons.act_intent && (
              <IntentKeys
                choices={allIntents.filter((intent) => buttons[intent])}
                active={data.activeIntent || buttons.act_intent.state.replace(/^intent_/, '')}
                onSelect={press}
              />
            )}
          </section>
          <div className="HumanToolbar__middle">
            {(!!data.itemActions?.length ||
              !!data.powers?.abilities.length ||
              data.powers?.psi ||
              data.powers?.vampire ||
              data.powers?.technomancer) && (
              <PowerPanel itemActions={data.itemActions} powers={data.powers} />
            )}
            <div className="HumanToolbar__idle">{sidebarBackground('idle')}</div>
          </div>
          {!!(data.storage?.length || pockets?.length) && (
            <CollapsibleSection
              className="HumanToolbar__storage"
              title="Quick Storage"
            >
              <ul>
                {data.storage?.map(({ ref, name, slot, sprite, heldRef, commands }) => (
                  <li key={ref}>
                    <Button
                      {...{
                        role: 'button',
                        title: name,
                        'aria-label': `${heldRef ? 'Store in' : 'Open'} ${name} \u00b7 ${slot}`,
                      }}
                      className="HumanToolbar__storageShortcut"
                      color="transparent"
                      onClick={(event) => {
                        act('openStorage', { ref, heldRef, openOnly: event.shiftKey });
                        focusMap();
                      }}
                      onContextMenu={(event) => actions.show(event, [
                        ['Open', () => act('openStorage', { ref, heldRef, openOnly: true })],
                      ], commands, (command) => act('itemCommand', { ref, command }))}
                    >
                      <span className="HumanToolbar__storageSprite">
                        {sprite ? (
                          <HudSprite sprite={sprite} />
                        ) : (
                          <Icon name="box-open" />
                        )}
                      </span>
                      <span className="HumanToolbar__storageLabel">
                        <span className="HumanToolbar__storageText">{name}</span>
                        <small>{slot}</small>
                      </span>
                      <span className="HumanToolbar__storageArrow" aria-hidden="true">
                        &rsaquo;
                      </span>
                    </Button>
                  </li>
                ))}
                {pockets?.map((pocket) => {
                  const {
                    key,
                    label,
                    item,
                    sprite,
                    itemRef,
                    heldRef,
                    pocketOwnerRef,
                    tooLarge,
                  } = pocket;
                  const canMove = item ? pocket.canTake || (!!heldRef && key !== 'headtails') : pocket.canStow;
                  const contents = `${label} \u00b7 ${item || 'Empty'}${tooLarge ? ' \u00b7 Too large' : ''}`;
                  const params = { slot: key, itemRef, heldRef, pocketOwnerRef };
                  return (
                    <li key={key}>
                      <button
                        type="button"
                        className="HumanToolbar__pocketContents"
                        aria-label={contents}
                        title={item || label}
                        aria-disabled={!canMove}
                        onContextMenu={(event) => actions.show(event,
                          canMove ? [[item ? (heldRef ? 'Use held item' : 'Take') : 'Store', () => act('pocket', params)]] : [],
                          pocket.commands,
                          itemRef ? (command) => act('itemCommand', { ...params, command }) : undefined,
                        )}
                        onClick={(event) => {
                          if (!canMove) return;
                          act('pocket', params);
                          if (event.detail) focusMap();
                        }}
                      >
                        <span className="HumanToolbar__storageSprite">
                          {sprite ? (
                            <HudSprite sprite={sprite} />
                          ) : (
                            <Icon name="inbox" />
                          )}
                        </span>
                        <span className="HumanToolbar__storageLabel">
                          <span className="HumanToolbar__storageText">
                            {item || 'Empty'}
                          </span>
                          <small>{label}</small>
                        </span>
                        {!!tooLarge && (
                          <small className="HumanToolbar__pocketWarning">
                            Too large
                          </small>
                        )}
                      </button>
                    </li>
                  );
                })}
              </ul>
            </CollapsibleSection>
          )}
        </div>
        <div className="HumanToolbar__gear">
          <BackgroundSettingsMenu preferences={preferences} settings={backgrounds.settings} save={backgrounds.save} />
          {button('equipment')}
        </div>
        </Cockpit>
      </Pane.Content>
    </Pane>
  );
}
