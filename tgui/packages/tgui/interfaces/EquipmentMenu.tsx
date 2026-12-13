import { useState } from 'react';
import { Icon } from 'tgui-core/components';
import { UI_DISABLED, UI_INTERACTIVE } from 'tgui-core/constants';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Pane } from '../layouts';
import { useEquipmentDrawer } from './EquipmentMenu/drawer';

export type Pocket = {
  key: string;
  label: string;
  item: string | null;
  sprite: string | null;
  itemRef: string | null;
  heldRef: string | null;
  pocketOwnerRef: string | null;
  canStow: BooleanLike;
  canTake: BooleanLike;
  tooLarge: BooleanLike;
};

type Slot = {
  key: string;
  label: string;
  group: string;
  item: string | null;
  itemRef: string | null;
  sprite: string | null;
  description: string | null;
  underneath?: string;
  attach?: BooleanLike;
  attachments?: { name: string; ref: string }[];
  pockets?: Pocket[];
  storagePocket?: Pocket;
  blocker: string | null;
  blockerRef: string | null;
  available: BooleanLike;
  removable: BooleanLike;
  equipLabel: string | null;
};

type EquipmentData = {
  viewTiles: [number, number];
  folding: BooleanLike;
  slots: Slot[];
  innatePockets: Pocket[];
  quickEquipSlot: string | null;
  hands: {
    key: string;
    name: string;
    state: string;
    item: string | null;
    sprite: string | null;
    restricted: boolean;
  }[];
  heldRef: string | null;
  pocketOwnerRef: string | null;
  canStow: BooleanLike;
  canTake: BooleanLike;
  tooLarge: BooleanLike;
};

type Slot = {
  key: string;
  label: string;
  group: string;
  item: string | null;
  itemRef: string | null;
  sprite: string | null;
  description: string | null;
  underneath?: string;
  attach?: BooleanLike;
  attachments?: { name: string; ref: string }[];
  pockets?: Pocket[];
  storagePocket?: Pocket;
  blocker: string | null;
  blockerRef: string | null;
  available: BooleanLike;
  removable: BooleanLike;
  equipLabel: string | null;
};

type EquipmentData = {
  viewTiles: [number, number];
  folding: BooleanLike;
  slots: Slot[];
  innatePockets: Pocket[];
  quickEquipSlot: string | null;
  activeHand: 'left' | 'right';
  leftHand: string | null;
  rightHand: string | null;
  leftSprite: string | null;
  rightSprite: string | null;
  heldRef: string | null;
};

const layerOrder = [
  'Outer layer',
  'Base layer',
  'Personal gear',
  'Carried equipment',
];

function Sprite({ src, fallback }: { src: string | null; fallback: string }) {
  return src ? (
    <img src={src} alt="" draggable={false} />
  ) : (
    <Icon name={fallback} />
  );
}

export const EquipmentMenu = () => {
  const { act, config, data } = useBackend<EquipmentData>();
  const [showEmpty, setShowEmpty] = useState(false);
  const [selection, setSelection] = useState('');
  const [showDetails, setShowDetails] = useState(false);
  const [folding, setFolding] = useState(false);
  useEquipmentDrawer(data.viewTiles, folding || !!data.folding);

  function selectItem(key: string) {
    setSelection(key);
    setShowDetails(true);
  }

  const groups = [
    ...new Set([...layerOrder, ...data.slots.map((slot) => slot.group)]),
  ];
  const visible = groups.flatMap((group) =>
    data.slots.filter(
      (slot) =>
        slot.group === group &&
        (slot.item || slot.storagePocket || showEmpty || (slot.available && slot.equipLabel)),
    ),
  );
  const quickTarget = data.slots.find(
    (slot) => slot.key === data.quickEquipSlot,
  );
  const selected =
    visible.find((slot) => slot.key === selection) ||
    visible.find(
      (slot) => slot.available && slot.equipLabel && !slot.blocker,
    ) ||
    visible[0];

  return (
    <Pane>
      <Pane.Content fitted className="EquipmentMenu">
        <button
          type="button"
          className="EquipmentMenu__handle"
          aria-label="Roll down equipment"
          title="Roll down equipment"
          onClick={() => setFolding(true)}
        >
          <Icon name="layer-group" />
          <strong>Equipment</strong>
          <Icon name="chevron-down" />
        </button>
        <div className="EquipmentMenu__hands">
          {data.hands?.map(({ key: hand, name, state, item, sprite, restricted }) => {
            const active = state === 'hand_active';
            return (
              <button
                type="button"
                className="EquipmentMenu__hand"
                key={hand}
                title={restricted ? 'Pocket-sized items and buttons only' : name}
                aria-pressed={active}
                onClick={() => act('hand', { hand })}
              >
                <span className="EquipmentMenu__handIcon">
                  <Sprite src={sprite} fallback="hand-paper" />
                </span>
                <span>
                  <small>
                    {name}
                    {active && ' \u00b7 Active'}
                  </small>
                  <strong>
                    {item || 'Empty'}
                  </strong>
                </span>
              </button>
            );
          })}
          {quickTarget && (
            <button
              type="button"
              className="EquipmentMenu__equipHeld"
              title={`Equip in ${quickTarget.label}`}
              onClick={() =>
                act('equip', {
                  slot: quickTarget.key,
                  itemRef: quickTarget.itemRef,
                  heldRef: data.heldRef,
                })
              }
            >
              Equip
            </button>
          )}
        </div>
        <div
          className="EquipmentMenu__body"
          data-details={!!selected && showDetails}
        >
          <div className="EquipmentMenu__inventory">
            <div className="EquipmentMenu__toolbar">
              <strong>Loadout</strong>
              <label>
                <input
                  type="checkbox"
                  checked={showEmpty}
                  onChange={(event) => setShowEmpty(event.currentTarget.checked)}
                />
                Empty slots
              </label>
            </div>
            <div className="EquipmentMenu__list">
              {groups.map((group) => {
                const rows = visible.filter((slot) => slot.group === group);
                if (!rows.length) return null;
                return (
                  <section key={group}>
                    <h3>{group}</h3>
                    {rows.map((slot) => (
                      <button
                        type="button"
                        className="EquipmentMenu__row"
                        key={slot.key}
                        aria-pressed={selected?.key === slot.key}
                        onClick={() => selectItem(slot.key)}
                      >
                        <span className="EquipmentMenu__thumbnail">
                          <Sprite
                            src={slot.sprite}
                            fallback={slot.item ? 'layer-group' : 'plus'}
                          />
                        </span>
                        <span className="EquipmentMenu__rowText">
                          <strong>{slot.item || slot.label}</strong>
                          <small>
                            {slot.item
                              ? slot.label
                              : !slot.available
                                ? 'Unavailable'
                                : slot.storagePocket
                                  ? 'Empty'
                                  : 'Empty slot'}
                            {slot.blocker
                              ? ' \u00b7 Covered'
                              : slot.equipLabel && slot.available
                                ? ' \u00b7 ' + slot.equipLabel
                                : ''}
                          </small>
                        </span>
                      </button>
                    ))}
                  </section>
                );
              })}
              {!!data.innatePockets?.length && (
                <Pockets pockets={data.innatePockets} />
              )}
              {!visible.length && !data.innatePockets?.length && (
                <p>
                  No equipment worn or carried. Pick up an item to see where it
                  fits.
                </p>
              )}
            </div>
          </div>
          {selected && (
            <ItemDetails
              slot={selected}
              onSelect={selectItem}
              onBack={() => setShowDetails(false)}
            />
          )}
        </div>
        {config.status <
          (config.user?.observer ? UI_DISABLED : UI_INTERACTIVE) && (
          <div className="Window__dimmer" />
        )}
      </Pane.Content>
    </Pane>
  );
};

function Pockets({
  pockets,
  showHeading = true,
}: {
  pockets: Pocket[];
  showHeading?: boolean;
}) {
  const { act } = useBackend<EquipmentData>();
  return (
    <section className="EquipmentMenu__pockets" aria-label="Pockets">
      {showHeading && <h3>Pockets</h3>}
      {pockets.map((pocket) => {
        const params = {
          slot: pocket.key,
          itemRef: pocket.itemRef,
          heldRef: pocket.heldRef,
          pocketOwnerRef: pocket.pocketOwnerRef,
        };
        return (
          <button
            key={pocket.key}
            type="button"
            className="EquipmentMenu__pocket"
            disabled={pocket.item ? !pocket.canTake : !pocket.canStow}
            title={pocket.item || undefined}
            onClick={() => act('pocket', params)}
          >
            <small>{pocket.label}</small>
            <span>{pocket.item || 'Empty'}</span>
            {!!pocket.tooLarge && (
              <small className="EquipmentMenu__pocketWarning">Too large</small>
            )}
          </button>
        );
      })}
    </section>
  );
}

function ItemDetails({
  slot,
  onSelect,
  onBack,
}: {
  onBack: () => void;
  slot: Slot;
  onSelect: (key: string) => void;
}) {
  const { act, data } = useBackend<EquipmentData>();
  const params = {
    slot: slot.key,
    itemRef: slot.itemRef,
    heldRef: data.heldRef,
  };
  const held = data.hands?.find((hand) => hand.state === 'hand_active')?.item;
  const covering = data.slots.find(
    (other) => slot.blockerRef && other.itemRef === slot.blockerRef,
  );
  const underneath = data.slots.filter(
    (other) => other.item && slot.itemRef && other.blockerRef === slot.itemRef,
  );
  return (
    <div className="EquipmentMenu__detail">
      <button type="button" className="EquipmentMenu__back" onClick={onBack}>
        <Icon name="chevron-left" /> Loadout
      </button>
      <div className="EquipmentMenu__stage">
        <Sprite
          src={slot.sprite}
          fallback={slot.item ? 'layer-group' : 'plus'}
        />
      </div>
      <small>
        {slot.group} / {slot.label}
      </small>
      <h2>{slot.item || slot.label}</h2>
      {slot.description && <p>{slot.description}</p>}
      {!!slot.pockets?.length && (
        <Pockets pockets={slot.pockets} />
      )}
      {slot.storagePocket && (
        <Pockets pockets={[slot.storagePocket]} showHeading={false} />
      )}
      {!slot.item && !slot.storagePocket && (
        <p>
          {!slot.available
            ? 'This slot is unavailable.'
            : held
              ? 'This slot is empty.'
              : 'Hold an item to equip it here.'}
        </p>
      )}
      {!!(slot.blocker || slot.underneath || underneath.length) && (
        <div className="EquipmentMenu__layers">
          {slot.blocker && (
            <>
              <small>Covered by</small>
              {covering ? (
                <button type="button" onClick={() => onSelect(covering.key)}>
                  {slot.blocker} {'\u203a'}
                </button>
              ) : (
                <span>{slot.blocker}</span>
              )}
            </>
          )}
          {!!(slot.underneath || underneath.length) && (
            <small>Worn underneath</small>
          )}
          {slot.underneath && <span>{slot.underneath}</span>}
          {underneath.map((inner) => (
            <button
              type="button"
              key={inner.key}
              onClick={() => onSelect(inner.key)}
            >
              {inner.item} {'\u203a'}
            </button>
          ))}
        </div>
      )}
      {!!slot.attachments?.length && (
        <div className="EquipmentMenu__layers">
          <small>Attached</small>
          {slot.attachments.map((attachment) => (
            <button
              type="button"
              key={attachment.ref}
              title={'Detach ' + attachment.name}
              disabled={!!slot.blocker || !!held}
              onClick={() =>
                act('detach', { ...params, accessory: attachment.ref })
              }
            >
              <Icon name="unlink" /> {attachment.name}
            </button>
          ))}
        </div>
      )}
      <div className="EquipmentMenu__actions">
        {slot.equipLabel && slot.key !== data.quickEquipSlot && (
          <button
            type="button"
            className="EquipmentMenu__primary"
            disabled={!!slot.blocker || !slot.available}
            onClick={() => act('equip', params)}
          >
            <Icon name="plus" /> Equip {held}
          </button>
        )}
        {slot.item && !slot.storagePocket && (
          <>
            <button
              type="button"
              className="EquipmentMenu__primary"
              title={
                held
                  ? 'Empty your active hand to remove this item'
                  : 'Take into your active hand'
              }
              disabled={!!slot.blocker || !!held || !slot.removable}
              onClick={() => act('remove', params)}
            >
              <Icon name="arrow-up" /> Remove
            </button>
            <button
              type="button"
              disabled={!!slot.blocker}
              title={
                slot.attach
                  ? 'Attach the held accessory'
                  : 'Alt-click for the alternate action'
              }
              onClick={(event) =>
                act('interact', { ...params, alternate: event.altKey })
              }
            >
              {slot.attach ? 'Attach ' + held : 'Use item'}
            </button>
          </>
        )}
      </div>
    </div>
  );
}
