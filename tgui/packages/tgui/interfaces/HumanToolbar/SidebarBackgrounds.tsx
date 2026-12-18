import { storage } from 'common/storage';
import { useEffect, useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';
import { type Menu, useMenuOpacity } from '../menuOpacity';
import { SidebarCutPaper } from './SidebarCutPaper';
import { SidebarSurveyChart } from './SidebarSurveyChart';

type BackgroundRenderer = 'cut-paper' | 'survey-chart';

type BackgroundSettings = {
  enabled: boolean;
  renderer: BackgroundRenderer;
  color: string | null;
  intensity: number;
};

export type BackgroundArea = 'idle' | 'hands' | 'health' | 'status';

const areas = {
  idle: { label: 'Empty space', dark: '#737e8b', light: '#626e7a' },
  hands: { label: 'Hands', dark: '#b3c7d1', light: '#354d56' },
  health: { label: 'Health doll', dark: '#a4c0b0', light: '#3d6251' },
  status: { label: 'Status', dark: '#737e8b', light: '#626e7a' },
} satisfies Record<BackgroundArea, { label: string; dark: string; light: string }>;

const backgroundDefaults: Record<BackgroundArea, BackgroundSettings> = {
  idle: { enabled: true, renderer: 'survey-chart', color: null, intensity: 70 },
  hands: { enabled: true, renderer: 'cut-paper', color: '#767f7a', intensity: 70 },
  health: { enabled: true, renderer: 'cut-paper', color: null, intensity: 70 },
  status: { enabled: true, renderer: 'cut-paper', color: null, intensity: 35 },
};

const backgroundAreas: BackgroundArea[] = ['idle', 'hands', 'health', 'status'];
function storageKey(area: BackgroundArea) {
  return `human-toolbar-${area}-particles`;
}

function loadSettings(area: BackgroundArea, saved: Partial<BackgroundSettings> | null): BackgroundSettings {
  const settings = { ...backgroundDefaults[area] };
  if (typeof saved?.enabled === 'boolean') settings.enabled = saved.enabled;
  if (saved?.renderer === 'cut-paper' || saved?.renderer === 'survey-chart') {
    settings.renderer = saved.renderer;
  }
  if (typeof saved?.color === 'string' && /^#[\da-f]{6}$/i.test(saved.color)) {
    // The old idle texture saved its gray default with the other settings.
    if (area !== 'idle' || saved.color.toLowerCase() !== '#d4d4d4') {
      settings.color = saved.color;
    }
  }
  if (typeof saved?.intensity === 'number' && Number.isFinite(saved.intensity)) {
    settings.intensity = Math.min(70, Math.max(1, saved.intensity));
  }
  return settings;
}

function themeColor(area: BackgroundArea) {
  const theme = document.documentElement.dataset.sidebarTheme === 'light' ? 'light' : 'dark';
  return areas[area][theme];
}

export function SidebarBackground({
  area,
  settings,
  light,
}: {
  area: BackgroundArea;
  settings: BackgroundSettings;
  light: boolean;
}) {
  if (!settings.enabled) return null;
  const color = settings.color ?? areas[area][light ? 'light' : 'dark'];

  if (settings.renderer === 'survey-chart') {
    return (
      <SidebarSurveyChart
        color={color}
        intensity={settings.intensity * (area === 'idle' ? 1 : 0.5)}
        light={light}
      />
    );
  }

  return (
    <SidebarCutPaper
      color={color}
      intensity={settings.intensity}
      variant={backgroundAreas.indexOf(area)}
    />
  );
}


export function useSidebarPreferences(act: (action: string, params: { right: boolean } | { menu: Menu; opacity: number }) => void) {
  const [right, setRight] = useState(false);
  const [hidePockets, setHidePockets] = useState(false);
  const edited = useRef(false);
  useEffect(() => {
    let mounted = true;
    void storage.get('sidebar-preferences').then((saved) => {
      if (!mounted || edited.current || !saved) return;
      setRight(!!saved.right);
      setHidePockets(!!(saved.hidePockets ?? saved.hideEmpty));
      act('dockSide', { right: !!saved.right });
    }).catch(() => {});
    return () => { mounted = false; };
  }, []);
  function change(dockRight: boolean, hide: boolean) {
    edited.current = true;
    setRight(dockRight);
    setHidePockets(hide);
    act('dockSide', { right: dockRight });
    void storage.set('sidebar-preferences', { right: dockRight, hidePockets: hide }).catch(() => {});
  }
  function preview(menu: Menu, opacity: number) {
    act('menuOpacity', { menu, opacity });
  }
  return { right, hidePockets, change, preview };
}

export function useSidebarBackgrounds() {
  const [settings, setSettings] = useState(backgroundDefaults);
  const edited = useRef(new Set<BackgroundArea>());
  const [light, setLight] = useState(
    () => document.documentElement.dataset.sidebarTheme === 'light',
  );

  useEffect(() => {
    const root = document.documentElement;
    const theme = new MutationObserver(() => setLight(root.dataset.sidebarTheme === 'light'));
    theme.observe(root, { attributes: true, attributeFilter: ['data-sidebar-theme'] });
    return () => theme.disconnect();
  }, []);

  useEffect(() => {
    let mounted = true;
    for (const area of backgroundAreas) {
      void storage.get(storageKey(area)).then(async (stored) => {
        const saved = stored ?? (await storage.get(`human-toolbar-${area}-waves`));
        if (mounted && !edited.current.has(area)) {
          setSettings((current) => ({ ...current, [area]: loadSettings(area, saved) }));
        }
      }).catch(() => {});
    }
    return () => { mounted = false; };
  }, []);

  function save(area: BackgroundArea, next: BackgroundSettings) {
    edited.current.add(area);
    setSettings((current) => ({ ...current, [area]: next }));
    void storage.set(storageKey(area), next).catch(() => {});
  }

  return { settings, light, save };
}

function OpacitySlider({ menu, preview }: {
  menu: Menu;
  preview: (menu: Menu, opacity: number) => void;
}) {
  const [opacity, save] = useMenuOpacity(menu);
  const label = menu === 'EquipmentMenu' ? 'Equipment' : 'Storage';
  return (
    <label>
      {label}
      <input
        type="range"
        aria-label={label + ' opacity'}
        min={20}
        max={100}
        step={5}
        value={opacity}
        onChange={(event) => {
          const next = event.currentTarget.valueAsNumber;
          save(next);
          preview(menu, next);
        }}
      />
      <output>{opacity}%</output>
    </label>
  );
}

export function BackgroundSettingsMenu({
  preferences,
  settings: presets,
  save: saveArea,
}: Pick<ReturnType<typeof useSidebarBackgrounds>, 'settings' | 'save'> & { preferences: ReturnType<typeof useSidebarPreferences> }) {
  const [area, setArea] = useState<BackgroundArea>('idle');
  const settings = presets[area];
  function save(next: BackgroundSettings) {
    saveArea(area, next);
  }

  return (
    <details className="HumanToolbar__particleSettings">
      <summary title="Sidebar settings" aria-label="Sidebar settings">
        <Icon name="gear" aria-hidden="true" />
      </summary>
      <div className="HumanToolbar__particleSettingsPanel">
        <label>
          <input type="checkbox" checked={preferences.right}
            onChange={(event) => preferences.change(event.currentTarget.checked, preferences.hidePockets)} />
          Dock on right
        </label>
        <label>
          <input type="checkbox" checked={preferences.hidePockets}
            onChange={(event) => preferences.change(preferences.right, event.currentTarget.checked)} />
          Hide Pockets
        </label>
        <strong>Window opacity</strong>
        <OpacitySlider menu="EquipmentMenu" preview={preferences.preview} />
        <OpacitySlider menu="ItemStorage" preview={preferences.preview} />
        <label>
          Background
          <select
            value={area}
            onChange={(event) => setArea(event.currentTarget.value as BackgroundArea)}
          >
            {backgroundAreas.map((id) => (
              <option key={id} value={id}>{areas[id].label}</option>
            ))}
          </select>
        </label>
        <label>
          <input
            type="checkbox"
            checked={settings.enabled}
            onChange={(event) => save({ ...settings, enabled: event.currentTarget.checked })}
          />
          Enable background
        </label>
        <label>
          Renderer
          <select
            value={settings.renderer}
            onChange={(event) => save({ ...settings, renderer: event.currentTarget.value as BackgroundRenderer })}
          >
            <option value="cut-paper">Cut Paper</option>
            <option value="survey-chart">Survey Chart</option>
          </select>
        </label>
        <label>
          Color
          <input
            type="color"
            value={settings.color ?? themeColor(area)}
            onChange={(event) => save({ ...settings, color: event.currentTarget.value })}
          />
        </label>
        <label>
          Intensity
          <input
            type="range"
            min={1}
            max={70}
            value={settings.intensity}
            onChange={(event) => save({ ...settings, intensity: event.currentTarget.valueAsNumber })}
          />
          <output>{settings.intensity}</output>
        </label>
        <button type="button" onClick={() => save(backgroundDefaults[area])}>Reset defaults</button>
      </div>
    </details>
  );
}
