import { HudSprite, type HudSpriteData } from './HumanToolbar/HudSprite';
import { type MouseEvent, useState } from 'react';
import { openingGrid, type Placement, type SavedCells } from './storageGrid';
import { Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { type ItemAction, useInventoryActions } from './EquipmentMenu/ItemActions';
import { Window } from '../layouts';
import { useInventoryOpacity } from './menuOpacity';
import { storagePosition } from './storagePosition';

type StoredItem = {
  ref: string;
  name: string;
  sprite: HudSpriteData | null;
  count: number;
  detail: string | null;
  container: BooleanLike;
  canInsert?: BooleanLike;
  stackAmount?: number;
  usage?: number;
};

type UsageUnit = 'space' | 'slot' | 'sheet';

type StorageData = {
  faction?: string | null;
  items: StoredItem[];
  cells?: SavedCells;
  paddingCells?: number[] | null;
  capacity: { used: number; limit: number };
  usageUnit?: UsageUnit;
  held: string | null;
  heldRef: string | null;
  heldUsage?: number;
  targetRef?: string;
  storeWarning?: string | null;
  blocked?: BooleanLike;
  itemAction?: string;
  storageWindows?: string[];
  dockRight?: BooleanLike;
  containerSprite?: HudSpriteData;
  containerCommands?: string[];
};

function cellStyle(columns: number, { start, span, vertical }: Placement) {
  return {
    gridColumn: `${start % columns + 1} / span ${vertical ? 1 : span}`,
    gridRow: `${Math.floor(start / columns) + 1} / span ${vertical ? span : 1}`,
  };
}

export function ItemStorage() {
  useInventoryOpacity('ItemStorage');
  const { act, data } = useBackend<StorageData>();
  const { items, capacity, usageUnit, held, heldRef, itemAction, storeWarning } =
    data;
  const actions = useInventoryActions(JSON.stringify([heldRef, items.map((item) => item.ref)]));
  const free = Math.max(0, capacity.limit - capacity.used);
  const unit = usageUnit ?? 'space';
  const label = unit === 'space' ? 'unit' : unit;
  const units = capacity.limit === 1 ? label : label + 's';
  const heldUsage = data.heldUsage ?? 1;
  const target = data.targetRef ?? heldRef;
  const grid = openingGrid(
    items,
    capacity.limit,
    free,
    data.cells ?? {},
    data.paddingCells ?? [],
  );
  const [hover, setHover] = useState<number | null>(null);
  const { columns } = grid;
  const [opening] = useState(() => ({ width: grid.width, height: grid.height }));
  const eligible = !!held && !storeWarning && heldUsage > 0 && heldUsage <= free;
  const firstCell = eligible && target && !data.blocked
    ? grid.vacant.find((cell) => grid.preview(cell, heldUsage, target))
    : undefined;
  const canStore = firstCell !== undefined;
  const placement = canStore && target && hover !== null
    ? grid.preview(hover, heldUsage, target)
    : null;
  const preview = placement ?? (eligible && !data.blocked && hover !== null
    ? grid.blockedPreview(hover, heldUsage)
    : null);

  function clickItem(item: StoredItem, event: MouseEvent<HTMLButtonElement>) {
    if (event.type === 'auxclick' && event.button !== 1) return;
    event.preventDefault();
    act('item', {
      item: item.ref,
      heldRef,
      middle: event.button === 1,
      shift: event.shiftKey,
      alt: event.altKey,
      ctrl: event.ctrlKey,
    });
  }

  return (
    <div style={{ display: 'contents' }} onMouseDownCapture={(event) => {
      if (event.button === 2 && (event.target as Element).closest('.TitleBar')) event.stopPropagation();
    }} onContextMenu={(event) => {
      if ((event.target as Element).closest('.TitleBar')) {
        actions.show(event, [], data.containerCommands,
          (command) => act('containerCommand', { command, heldRef }),
        );
      }
    }}>
    <Window
      theme="inventory"
      resizable={false}
      width={opening.width}
      height={Math.min(opening.height, Math.floor(window.screen.availHeight * 0.85))}
      initialPosition={(size) =>
        storagePosition(size, data.storageWindows ?? [], !!data.dockRight)
      }
      titleIcon={
        <span className="ItemStorage__titleIcon">
          {data.containerSprite ? (
            <HudSprite sprite={data.containerSprite} />
          ) : (
            <Icon name="box" />
          )}
        </span>
      }
    >
      <Window.Content
        fitted
        data-can-store={canStore}
        data-faction={data.faction}
        data-unit={unit}
        onClick={(event: MouseEvent<HTMLDivElement>) => {
          if (!canStore || event.altKey) return;
          if ((event.target as Element).closest('button, .InventoryActions')) return;
          const cell = (event.target as Element).closest<HTMLElement>('[data-cell]');
          if (!target) return;
          const placement = grid.preview(
            cell ? Number(cell.dataset.cell) : firstCell,
            heldUsage,
            target,
          );
          if (!placement) return;
          act('store', { heldRef, cell: placement.start, vertical: placement.vertical });
        }}
        className="ItemStorage"
      >
        {actions.popup}
        <div className="ItemStorage__contents">
          {items.length || free > 0 ? (
            <ul className="ItemStorage__list" aria-label="Stored items">
              {items.map((item) => (
                <li
                  key={item.ref}
                  data-vertical={grid.positions.get(item.ref)?.vertical}
                  data-insert={!!item.canInsert}
                  data-stack={!!item.stackAmount}
                  onMouseMove={(event) => {
                    if (!eligible || data.blocked || item.canInsert || item.stackAmount) return;
                    const { start, span, vertical } = grid.positions.get(item.ref)!;
                    const rect = event.currentTarget.getBoundingClientRect();
                    const fraction = vertical
                      ? (event.clientY - rect.top) / rect.height
                      : (event.clientX - rect.left) / rect.width;
                    const offset = Math.min(span - 1, Math.floor(fraction * span));
                    setHover(start + offset * (vertical ? columns : 1));
                  }}
                  onMouseLeave={() => setHover(null)}
                  style={cellStyle(columns, grid.positions.get(item.ref)!)}
                >
                  <button
                    type="button"
                    className="ItemStorage__item"
                    data-pickup={!heldRef && !held}
                    title={item.name}
                    aria-label={[
                      item.stackAmount
                        ? `Add ${item.stackAmount} to ${item.name}`
                        : item.canInsert
                          ? `Store ${held} in ${item.name}`
                          : itemAction ? `${itemAction} ${item.name}` : item.name,
                      item.usage != null && `${item.usage} / ${capacity.limit} ${units}`,
                    ].filter(Boolean).join('\n')}
                    onClick={(event) => clickItem(item, event)}
                    onAuxClick={(event) => clickItem(item, event)}
                    onContextMenu={(event) => {
                      const params = { item: item.ref, heldRef };
                      const options: ItemAction[] = [
                        [itemAction || (item.stackAmount ? 'Stack' : item.canInsert ? 'Insert' : held ? 'Use held item' : 'Take'), () => act('item', params)],
                      ];
                      if (item.container) {
                        options.push(['Open', () => act('item', { ...params, middle: true })]);
                      }
                      actions.show(event, options, [], () => act('item', { ...params, shift: true }));
                    }}
                  >
                    <span className="ItemStorage__well">
                      <span className="ItemStorage__sprite">
                        {item.sprite ? (
                          <HudSprite sprite={item.sprite} fit />
                        ) : (
                          <Icon name={item.container ? 'box' : 'cube'} />
                        )}
                      </span>
                      <span className="ItemStorage__quantities">
                        {item.detail && <span>{item.detail}</span>}
                        {item.count > 1 && <span>×{item.count}</span>}
                      </span>
                    </span>
                  </button>
                  {!!item.container && (
                    <button
                      type="button"
                      className="ItemStorage__open"
                      title={item.name}
                      aria-label={`Open ${item.name}`}
                      onClick={() =>
                        act('item', { item: item.ref, heldRef, middle: true })
                      }
                    >
                      <Icon name="folder-open" />
                    </button>
                  )}
                </li>
              ))}
              {grid.vacant.map((index) => (
                <li
                  key={`free-${index}`}
                  className="ItemStorage__vacant"
                  data-cell={index}
                  style={cellStyle(columns, { start: index, span: 1 })}
                  onMouseEnter={() => setHover(index)}
                  onMouseLeave={() => setHover(null)}
                  aria-hidden
                  title={held || undefined}
                />
              ))}
              {preview && (
                <li
                  className="ItemStorage__preview"
                  data-invalid={!placement}
                  style={cellStyle(columns, preview)}
                  aria-hidden
                />
              )}
            </ul>
          ) : (
            <p className="ItemStorage__empty">
              <Icon name="box-open" /> {canStore ? 'Click to store' : 'Empty'}
            </p>
          )}
        </div>
        {storeWarning && (
          <p className="ItemStorage__storeWarning" role="status">
            {storeWarning}
          </p>
        )}
      </Window.Content>
    </Window>
    </div>
  );
}
