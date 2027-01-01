import { HudSprite, type HudSpriteData } from './HumanToolbar/HudSprite';
import { type MouseEvent, useEffect, useState } from 'react';
import { Icon, ProgressBar } from 'tgui-core/components';
import { useBackend } from '../backend';
import { focusMap } from '../focus';
import { Cockpit, type CockpitData } from './HumanToolbar/Cockpit';
import { Pane } from '../layouts';
import { SidebarBackground, useSidebarBackgrounds, useSidebarPreferences } from './HumanToolbar/SidebarBackgrounds';
import { IntentKeys, type Intent } from './HumanToolbar/IntentKeys';
import { creatureKey } from './MobSidebar/creature';
import { TargetingDoll, type HealthPart } from './HumanToolbar/TargetingDoll';
import { siliconPresentation, siliconSections, siliconSecondarySections } from './MobSidebar/silicon';
import { observerPresentation } from './MobSidebarObserver';

type Entry = { name: string; group: string; ref?: string; sprite?: HudSpriteData; value?: string; active?: boolean; targetSelector?: boolean; intents?: Intent[] };
type Meter = { label: string; percent: number | null };
type FollowTarget = { ref: string; name: string; sprite: HudSpriteData; following: boolean };
type Ticket = { id: number; owner: string; excerpt?: string };
type Data = {
  articles?: { page: string; title: string; summary: string; image: string }[];
  cockpit?: CockpitData | null;
  zone?: string;
 tickets?: Ticket[]; spectating?: { nearby: FollowTarget[]; recent: FollowTarget[] }; activeIntent?: string; role: string; morph?: boolean; meters: Meter[]; controls: Entry[]; commands: Entry[]; targetParts?: HealthPart[]; zoneMap?: (string | null)[][] };
type Presented = { entry: Entry; label: string; icon?: string };
type Key = [section: string, label: string, icon?: string];

function presentation(entry: Entry, role: string): Key {
  const specialized = observerPresentation(entry.name, entry.group, role)
    ?? siliconPresentation(entry, role)
    ?? (role === 'Creature' || entry.group === 'IC.Maneuver' ? creatureKey(entry) : undefined);
  if (specialized) return specialized;
  if (entry.group === 'Abilities') return ['Abilities', entry.name];
  if (entry.group === 'IC.Maneuver') return ['Movement', entry.name];
  if (entry.group === 'Controls') {
    return ['Controls', entry.name];
  }
  if (!entry.ref) return [entry.group.startsWith('Admin') ? 'Administration' : 'Commands', entry.name];
  return [entry.group, entry.name];
}

const sectionOrder = ['Alerts', 'Navigation', 'Staff desk', 'Observation', 'Ghost roles', ...siliconSections, 'Controls', 'Host', 'Abilities', 'Spells', 'Actions', 'Movement', 'Commands', 'Administration'];

export function MobSidebar() {
  const { act, data } = useBackend<Data>();
  const backgrounds = useSidebarBackgrounds();
  useSidebarPreferences(act);
  const [selectedPage, setSelectedPage] = useState('');
  const [query, setQuery] = useState('');
  const [expanded, setExpanded] = useState<Record<string, boolean>>({});
  useEffect(() => {
    act('mounted');
    Byond.winget('hud_chat', 'background-color').then((color) => {
      if (!document.documentElement.dataset.sidebarTheme) {
        document.documentElement.dataset.sidebarTheme = color === '#eeeeee' ? 'light' : 'dark';
      }
    });
  }, []);
  const idle = (
    <div className="MobSidebar__idle" aria-hidden="true">
      <SidebarBackground area="idle" light={backgrounds.light} settings={backgrounds.settings.idle} />
    </div>
  );
  if (data.role === 'Lobby') {
    return (
      <Pane>
        <Pane.Content fitted className="HumanToolbar MobSidebar">
          <nav className="LobbyLore" aria-label="Aurora wiki">
            <h2 className="HumanToolbar__heading">Aurora Wiki</h2>
            {data.articles?.map(({ page, title, summary, image }) => (
              <button
                key={page}
                type="button"
                data-page={page}
                title={`Read ${title} on the Aurora wiki`}
                onClick={() => {
                  act('readLore', { page });
                  focusMap();
                }}>
                <img src={image} alt="" draggable={false} />
                <strong>{title} <Icon name="arrow-up-right-from-square" /></strong>
                <span>{summary}</span>
              </button>
            ))}
          </nav>
        </Pane.Content>
      </Pane>
    );
  }
  const filter = query.trim().toLowerCase();
  const intentControl = data.controls.find((entry) => entry.intents?.length);
  const showIntents = intentControl?.intents && ('intent ' + intentControl.intents.join(' ')).includes(filter);
  const aim = data.controls.find((entry) => entry.targetSelector);
  const hasTarget = !!(aim && data.zone && data.zoneMap);
  const organized = hasTarget && !data.morph && !filter;
  const sections = new Map<string, Presented[]>();
  for (const entry of [...data.controls, ...data.commands]) {
    if (entry === intentControl || (hasTarget && entry === aim)) continue;
    const [group, label, icon] = presentation(entry, data.role);
    if (!`${entry.name} ${entry.value ?? ''} ${label} ${group}`.toLowerCase().includes(filter)) continue;
    if (!sections.has(group)) sections.set(group, []);
    const keys = sections.get(group)!;
    // Identically named verbs invoke the same BYOND command.
    if (!entry.ref && keys.some((key) => !key.entry.ref && key.entry.name === entry.name)) continue;
    keys.push({ entry, label, icon });
  }

  function press(entry: Entry, event: MouseEvent<HTMLButtonElement>) {
    focusMap();
    if (!entry.ref) {
      Byond.command(entry.name.replace(/ /g, '-'));
      return;
    }
    const rect = event.currentTarget.querySelector('img')?.getBoundingClientRect();
    const aimed = rect && event.target instanceof HTMLImageElement;
    act('press', {
      ref: entry.ref,
      x: aimed ? 1 + Math.floor(32 * (event.clientX - rect.left) / rect.width) : 16,
      y: aimed ? 32 - Math.floor(32 * (event.clientY - rect.top) / rect.height) : 16,
      shift: event.shiftKey, ctrl: event.ctrlKey, alt: event.altKey,
    });
  }

  function actionKey({ entry, label, icon }: Presented, group: string) {
    return (
      <button key={entry.ref ?? `${entry.group}/${entry.name}`} title={entry.name}
        aria-pressed={typeof entry.active === 'boolean' || typeof entry.active === 'number' ? !!entry.active : undefined}
        data-active={!!entry.active} onClick={(event) => press(entry, event)}>
        {group === 'Module slots' && !entry.sprite && (
          <Icon name="plug" className="MobSidebar__emptyModule" aria-hidden="true" />
        )}
        {icon ? <Icon name={icon} /> : entry.sprite && <HudSprite sprite={entry.sprite} />}
        <span>{label}{entry.value && <small>{entry.value}</small>}</span>
      </button>
    );
  }

  const quickKeys = (sections.get('Controls') ?? []).filter(({ entry }) => !entry.targetSelector);
  const primary = sections.has('Module slots') ? 'Tools' : 'Abilities';
  function pageFor(group: string) {
    if (['Module slots', 'Field tools', 'Modules', 'Host', 'Abilities', 'Spells', 'Actions'].includes(group)) return primary;
    return group === 'Movement' ? 'Movement' : 'More';
  }
  const orderedGroups = Array.from(new Set([...sectionOrder, ...sections.keys()]));
  const pages = [primary, 'Movement', 'More'].filter((page) =>
    [...sections.keys()].some((group) => !['Alerts', 'Controls'].includes(group) && pageFor(group) === page));
  const page = pages.includes(selectedPage) ? selectedPage : pages[0];
  const meters = !filter && !!data.meters?.length && (
    <section className="MobSidebar__meters" aria-label="Condition">
      {data.meters.map(({ label, percent }) => (
        <div key={label} className="HumanToolbar__stamina HumanToolbar__battery">
          <span>{label}</span><span>{percent === null ? 'No cell' : `${percent}%`}</span>
          <ProgressBar {...{ role: 'progressbar' }} aria-label={label}
            aria-valuenow={percent ?? undefined} data-low={(percent ?? 0) <= 25}
            value={(percent ?? 0) / 100} empty />
        </div>
      ))}
    </section>
  );
  return (
    <Pane>
      <Pane.Content fitted className="HumanToolbar MobSidebar" data-organized={organized}>
        <Cockpit key={data.cockpit?.ref} mech={data.cockpit} active={data.activeIntent} intents={intentControl?.intents} onIntent={(intent) => { act('intent', { intent }); focusMap(); }}>
        {aim && data.zone && data.zoneMap && (
          <section className="HumanToolbar__healthRow MobSidebar__target" aria-label="Targeting">
            <div className="HumanToolbar__vitals">
              <h2 className="HumanToolbar__heading">Target</h2>
              <div className="HumanToolbar__condition">
                <SidebarBackground area="health" light={backgrounds.light} settings={backgrounds.settings.health} />
                <TargetingDoll target label="Target body part" parts={data.targetParts}
                  zone={data.zone} zoneMap={data.zoneMap} fallbackSprite={aim.sprite}
                  selectTarget={(point) => act('press', { ref: aim.ref, ...point })} />
              </div>
            </div>
          </section>
        )}
        {meters}
        {organized && quickKeys.length > 0 && <div className="MobSidebar__keys">
          {quickKeys.map((key) => actionKey(key, 'Controls'))}
        </div>}
        {showIntents && <IntentKeys choices={intentControl.intents!} active={data.activeIntent ?? ''}
          onSelect={(intent) => { act('intent', { intent }); focusMap(); }} />}
        {organized && pages.length > 0 && <nav className="MobSidebar__pages" aria-label="Sidebar sections">
          {pages.map((name) => <button key={name} aria-pressed={name === page} onClick={() => setSelectedPage(name)}>{name}</button>)}
        </nav>}
        <div className="MobSidebar__scroll" key={organized ? page : 'all'}>
          {orderedGroups.map((group) => {
            const entries = sections.get(group);
            if (!entries || (organized && (group === 'Controls' || (group !== 'Alerts' && pageFor(group) !== page)))) return null;
            const directory = group === 'Commands' || group === 'Administration';
            const secondary = directory || siliconSecondarySections.has(group) || (group === 'Movement' && data.role !== 'Creature');
            const open = organized || !!filter || (expanded[group] ?? (!secondary || sections.size === 1));
            return (
              <section key={group} data-section={group}>
                {organized ? (
                  group !== page && <h3 className="MobSidebar__subheading">{group}</h3>
                ) : <button className="HumanToolbar__heading MobSidebar__heading" aria-expanded={open}
                  onClick={() => { if (!filter) setExpanded({ ...expanded, [group]: !open }); }}>
                  {group}<Icon name={open ? 'chevron-down' : 'chevron-right'} />
                </button>}
                {open && <div className={directory ? 'MobSidebar__directory' : 'MobSidebar__keys'}>
                  {entries.map((key) => actionKey(key, group))}
                </div>}
              </section>
            );
          })}
          {!sections.size && !showIntents && filter && <p>No matching actions</p>}
          {!!data.tickets?.length && !filter && (
            <section className="MobSidebar__spectating">
              <h3 className="HumanToolbar__heading">Tickets</h3>
              {data.tickets.map(({ id, owner, excerpt }) => (
                <button key={id} title={`Open ticket #${id} from ${owner}`}
                  onClick={() => act('open_ticket', { id })}>
                  <small>#{id}</small>
                  <span>{owner}{excerpt && <small className="MobSidebar__ticketExcerpt">{excerpt}</small>}</span>
                  <Icon name="chevron-right" />
                </button>
              ))}
            </section>
          )}
          {data.spectating && !filter && (['recent', 'nearby'] as const).map((list) => (
            <section key={list} className="MobSidebar__spectating">
              <h3 className="HumanToolbar__heading">{list === 'nearby' ? 'Nearby' : 'Recently followed'}</h3>
              {data.spectating![list].map(({ ref, name, sprite, following }) => (
                <button key={ref} title={following ? `Stop following ${name}` : `Follow ${name}`}
                  data-active={!!following} onClick={() => { act(following ? 'stop_following' : 'follow', { ref }); focusMap(); }}>
                  <HudSprite sprite={sprite} /><span>{name}</span>
                  {following ? <small>Stop following</small> : <Icon name="chevron-right" />}
                </button>
              ))}
              {!data.spectating![list].length && <small>{list === 'nearby' ? 'No one in sight' : 'No recent targets'}</small>}
            </section>
          ))}
          {idle}
        </div>
        <label className="MobSidebar__search">
          <Icon name="magnifying-glass" />
          <input type="search" aria-label="Find an action" placeholder="Find an action" value={query}
            onChange={(event) => setQuery(event.target.value)}
            onKeyDown={(event) => { if (event.key === 'Escape') { setQuery(''); focusMap(); } }} />
        </label>
        </Cockpit>
      </Pane.Content>
    </Pane>
  );
}
