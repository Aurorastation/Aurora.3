import { useEffect, useLayoutEffect, useRef } from 'react';
import { Icon } from 'tgui-core/components';
import { useBackend } from '../backend';
import { focusMap } from '../focus';
import { Pane } from '../layouts';

export type ToolbarStatus = {
  id: string;
  ref: string;
  description: string;
};

type StatusBounds = {
  left: number;
  right: boolean;
  top: number;
  width: number;
  height: number;
};

const closeDuration = 180;

export function statusBounds(section: HTMLElement) {
  const { left, top, width, bottom } = section.getBoundingClientRect();
  const chips = section.querySelector('.HumanToolbar__statusList');
  return {
    left: Math.round(left),
    top: Math.round(top),
    width: Math.round(width),
    height: Math.ceil((chips?.getBoundingClientRect().bottom ?? bottom) - top),
    light: document.documentElement.dataset.sidebarTheme === 'light',
  };
}

const temporaryStatuses = [
  { id: 'fire', label: 'On fire', icon: 'fire', tone: 'danger' },
  { id: 'bleeding', label: 'Bleeding', icon: 'hand-holding-droplet', tone: 'danger' },
  { id: 'stasis', label: 'In stasis', icon: 'snowflake', tone: 'info' },
  { id: 'handcuffed', label: 'Handcuffed', icon: 'handcuffs', tone: 'warning' },
  { id: 'legcuffed', label: 'Legcuffed', icon: 'link', tone: 'warning' },
  { id: 'buckled', label: 'Buckled', icon: 'chair', tone: 'info' },
  { id: 'drunk', label: 'Drunk', icon: 'wine-glass', tone: 'warning' },
  { id: 'posing', label: 'Posing', icon: 'person', tone: 'info' },
];

export function getActiveStatuses(statuses: ToolbarStatus[] = []) {
  return temporaryStatuses.flatMap((status) => {
    const current = statuses.find(({ id }) => id === status.id);
    return current ? [{ ...status, current }] : [];
  });
}

export function StatusChips({
  statuses,
  expanded = false,
  onPress,
}: {
  statuses: ReturnType<typeof getActiveStatuses>;
  expanded?: boolean;
  onPress: (ref: string) => void;
}) {
  return (
    <div
      className="HumanToolbar__statusList"
      data-columns={statuses.length > 4 ? 2 : 1}
    >
      {statuses.map(({ id, label, icon, tone, current }) => (
        <button
          key={id}
          type="button"
          className="HumanToolbar__statusChip"
          data-tone={tone}
          aria-label={label}
          title={expanded ? current.description : undefined}
          onClick={() => onPress(current.ref)}
        >
          <Icon name={icon} aria-hidden="true" />
          {expanded && <span>{label}</span>}
        </button>
      ))}
    </div>
  );
}

export function HumanToolbarStatus() {
  const { act, data } = useBackend<{
    statuses: ToolbarStatus[];
    light: boolean;
    expanded: boolean;
    bounds: StatusBounds;
  }>();
  const statuses = getActiveStatuses(data.statuses);
  const { left, right, top, width, height } = data.bounds ?? {};
  const columns = statuses.length > 4 ? 2 : 1;
  const statusCount = statuses.length;
  const hasStatuses = statusCount > 0;
  const open = Boolean(data.expanded) && hasStatuses;
  const visibleBounds = useRef<string | null>(null);
  const section = useRef<HTMLElement>(null);

  // Resizing this native browser under the cursor interrupts hover and tooltips.
  // Keep its bounds steady while the contents fold, then hide it once.
  useLayoutEffect(() => {
    const hide = () => {
      Byond.winset(Byond.windowId, { 'is-visible': false });
      visibleBounds.current = null;
    };
    if (!open) {
      if (!visibleBounds.current || !hasStatuses || matchMedia('(prefers-reduced-motion: reduce)').matches) {
        hide();
        return;
      }
      const timer = window.setTimeout(hide, closeDuration);
      return () => window.clearTimeout(timer);
    }
    if (left == null || top == null || !width || !height) {
      hide();
      return;
    }
    const expandedWidth = Math.max(width, columns * 130 + (columns - 1) * 4 + 4);
    const contentHeight = Math.ceil(section.current?.getBoundingClientRect().height ?? height);
    const pos = `${right ? left + width - expandedWidth : left},${top}`;
    const size = `${expandedWidth}x${contentHeight || height}`;
    const key = `${pos}:${size}`;
    if (visibleBounds.current === key) return;
    visibleBounds.current = key;
    Byond.winset(Byond.windowId, {
      pos,
      size,
      'is-visible': true,
    });
  }, [left, right, top, width, height, columns, open, hasStatuses, statusCount]);

  useEffect(() => {
    document.documentElement.dataset.sidebarTheme = data.light ? 'light' : 'dark';
    act('mounted');
  }, [data.light]);

  return (
    <Pane>
      <Pane.Content fitted className="HumanToolbar HumanToolbar--statusOverlay">
        <section
          ref={section}
          aria-label="Status"
          data-open={open}
          onPointerEnter={() => { if (open) act('hold'); }}
          onPointerLeave={() => { if (open) act('leave'); }}
          onFocus={() => { if (open) act('hold'); }}
          onBlur={(event) => {
            if (open && !event.currentTarget.contains(event.relatedTarget) && !event.currentTarget.matches(':hover')) {
              act('leave');
            }
          }}
          onKeyDown={(event) => {
            if (event.key === 'Escape') {
              act('dismiss');
              focusMap();
            }
          }}
        >
          <h2 className="HumanToolbar__heading HumanToolbar__statusHeading">Status</h2>
          <div
            className="HumanToolbar__statusFold"
            style={{
              width: open ? '100%' : columns * 30 + (columns - 1) * 4,
              transitionDuration: `${closeDuration}ms`,
            }}
          >
            <StatusChips
              statuses={statuses}
              expanded
              onPress={(ref) => {
                if (!open) return;
                act('pressStatus', { ref });
                focusMap();
              }}
            />
          </div>
        </section>
      </Pane.Content>
    </Pane>
  );
}
