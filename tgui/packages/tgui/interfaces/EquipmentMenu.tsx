import { HudSprite, type HudSpriteData } from './HumanToolbar/HudSprite';
import { type ItemAction, useInventoryActions } from './EquipmentMenu/ItemActions';
import { useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';
import { UI_DISABLED, UI_INTERACTIVE } from 'tgui-core/constants';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Pane } from '../layouts';
import { screenMapBounds } from './storagePosition';
import { onPlayerTile, useEquipmentDrawer } from './EquipmentMenu/drawer';

export type Pocket = {
  key: string;
  label: string;
  item: string | null;
  sprite: HudSpriteData | null;
  commands?: string[];
  itemRef: string | null;
  heldRef: string | null;
  pocketOwnerRef: string | null;
  canStow: BooleanLike;
  canTake: BooleanLike;
  tooLarge: BooleanLike;
};

type Slot = Pick<Pocket, 'key' | 'label' | 'item' | 'sprite' | 'commands' | 'itemRef'> &
  Partial<Pocket> & {
    storage?: BooleanLike;
    description?: string;
    underneath?: string;
    attach?: BooleanLike;
    attachments?: { name: string; ref: string }[];
    blocker?: string;
    available?: BooleanLike;
    removable?: BooleanLike;
    equipLabel?: string;
  };

type EquipmentData = {
  faction?: string | null;
  storageWindows?: string[];
  dockRight?: BooleanLike;
  viewTiles: [number, number];
  folding: BooleanLike;
  slots: Slot[];
  placeholders: Record<string, string>;
  heldRef: string | null;
};

// Display order is independent of the species' equipment priority.
const slotStates: Record<string, string> = {
  head: 'hair',
  eyes: 'glasses',
  l_ear: 'l_ear',
  r_ear: 'r_ear',
  mask: 'mask',
  back: 'back',
  o_clothing: 'suit',
  'suit storage': 'suitstore',
  i_clothing: 'center',
  id: 'id',
  wrists: 'wrists',
  gloves: 'gloves',
  belt: 'belt',
  pants: 'pants',
  storage1: 'pocket',
  storage2: 'pocket',
  shoes: 'shoes',
  headtails: 'pocket',
};
const slotOrder = Object.keys(slotStates);

export const EquipmentMenu = () => {
  const { act, config, data } = useBackend<EquipmentData>();
  const actions = useInventoryActions(
    JSON.stringify([data.heldRef, data.slots.map((s) => s.itemRef)]),
    data.storageWindows,
  );
  const [folding, setFolding] = useState(false);
  useEquipmentDrawer(data.viewTiles, folding || !!data.folding, !!data.dockRight, actions.restoreMap);
  const drag = useRef<{
    id: number;
    x: number;
    y: number;
    moved: boolean;
    remove: () => void;
  } | null>(null);
  const suppressClick = useRef(false);

  function renderSlot(slot: Slot) {
    const { key, item, itemRef, pocketOwnerRef, storage, blocker } = slot;
    const state = slotStates[key];
    const pocket = 'pocketOwnerRef' in slot;
    const params = { slot: key, itemRef, heldRef: data.heldRef, pocketOwnerRef };
    const canTake = !data.heldRef && !blocker && (pocket ? slot.canTake : slot.removable);
    const remove = () => act(pocket ? 'pocket' : 'remove', params);
    const background = data.placeholders?.[state];
    const hint = blocker
      ? 'Covered by ' + blocker
      : storage
        ? 'Click to open. Drag onto your character to remove.'
        : slot.tooLarge
          ? 'Too large'
          : canTake
            ? 'Click to take'
            : slot.attach ? 'Attach accessory' : slot.equipLabel;
    const label = key === 'head' ? 'Head' : key === 'id' ? 'ID' : slot.label;
    const accessibleLabel = [label + ' — ' + (item || 'Empty'), hint, slot.description,
      slot.underneath && 'Underneath: ' + slot.underneath].filter(Boolean).join('\n');

    return (
      <button
        type="button"
        key={key}
        className="EquipmentMenu__slot"
        data-filled={!!item}
        data-storage={!!storage}
        title={item || label}
        aria-label={accessibleLabel}
        disabled={!item && !pocket && !slot.available}
        onPointerDown={(event) => {
          suppressClick.current = false;
          if (event.button !== 0 || !event.isPrimary || !item) return;
          // Keep receiving events when crossing from the browser into DreamSeeker.
          event.currentTarget.setPointerCapture(event.pointerId);
          drag.current = {
            id: event.pointerId, x: event.screenX, y: event.screenY,
            moved: false, remove: () => { if (canTake) remove(); },
          };
        }}
        onPointerMove={(event) => {
          const start = drag.current;
          if (start?.id !== event.pointerId) return;
          if (Math.hypot(event.screenX - start.x, event.screenY - start.y) > 5) {
            start.moved = true;
            event.currentTarget.dataset.dragging = 'true';
          }
        }}
        onLostPointerCapture={(event) => {
          delete event.currentTarget.dataset.dragging;
          drag.current = null;
        }}
        onPointerUp={(event) => {
          const start = drag.current;
          if (start?.id !== event.pointerId || !start.moved) return;
          suppressClick.current = true;
          const ratio = window.devicePixelRatio || 1;
          const point = { x: event.screenX * ratio, y: event.screenY * ratio };
          screenMapBounds().then((map) => {
            if (map && onPlayerTile(map, data.viewTiles, point)) start.remove();
          });
        }}
        onClick={(event) => {
          if (event.detail && suppressClick.current) return;
          if (storage) act('openStorage', params);
          else if (pocket) act('pocket', params);
          else if (slot.attach) act('interact', params);
          else if (slot.equipLabel) act('equip', params);
          else if (item && !data.heldRef) remove();
        }}
        onContextMenu={(event) => {
          const options: ItemAction[] = [];
          if (storage) options.push(['Open', () => act('openStorage', params)]);
          if (canTake) options.push(['Remove', remove]);
          if (slot.attach) options.push(['Attach', () => act('interact', params)]);
          for (const accessory of slot.attachments ?? []) {
            if (!data.heldRef) options.push(['Detach ' + accessory.name, () =>
              act('detach', { ...params, accessory: accessory.ref })]);
          }
          if (!item && pocket && slot.canStow) options.push(['Store', remove]);
          if (!item && !pocket && slot.equipLabel) options.push([slot.equipLabel, () => act('equip', params)]);
          actions.show(event, options, slot.commands,
            itemRef ? (command) => act('itemCommand', { ...params, command }) : undefined,
          );
        }}
      >
        {background && <img className="EquipmentMenu__symbol" src={background} alt="" />}
        {!!item && slot.sprite && <HudSprite sprite={slot.sprite} />}
        {blocker ? <Icon name="lock" /> : !!storage && <Icon name="folder-open" />}
      </button>
    );
  }

  return (
    <Pane theme="inventory">
      <Pane.Content fitted className="EquipmentMenu" data-faction={data.faction}>
        {actions.popup}
        <button
          type="button"
          className="EquipmentMenu__handle"
          aria-label="Roll down equipment"
          title="Roll down equipment"
          onClick={() => setFolding(true)}
        >
          <strong>Equipment</strong>
          <Icon name="chevron-down" />
        </button>
        <div className="EquipmentMenu__slots">
          {data.slots
            .slice()
            .sort((a, b) => slotOrder.indexOf(a.key) - slotOrder.indexOf(b.key))
            .map(renderSlot)}
        </div>
        {config.status <
          (config.user?.observer ? UI_DISABLED : UI_INTERACTIVE) && (
          <div className="Window__dimmer" />
        )}
      </Pane.Content>
    </Pane>
  );
};
