import { type ReactNode, useRef, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  KeyListener,
  LabeledList,
  NoticeBox,
  Section,
  Table,
} from 'tgui-core/components';
import type { KeyEvent } from 'tgui-core/events';
import { KEY_ESCAPE, KEY_SPACE } from 'tgui-core/keycodes';
import type { BooleanLike } from 'tgui-core/react';
import { capitalizeAll } from 'tgui-core/string';
import { useBackend } from '../backend';
import { suspendStart } from '../events/handlers/suspense';
import { Window } from '../layouts';
import { MinimapView } from './common/MinimapView';

type ShipGun = {
  name: string;
  caliber: string;
  ammunition: string;
  ammunition_type: string;
};

type NearbyTarget = {
  ref: string;
  name: string;
  x: number;
  y: number;
  type: 'ship' | 'sector' | 'hazard' | 'object';
  dir: number;
  landed: BooleanLike;
  distance: number;
  targeted: BooleanLike;
};

export type GunneryData = {
  guns: ShipGun[];
  cannon: ShipGun;
  gun_list: string[];
  entry_points: string[];
  z_levels: string[];
  selected_z: number;
  targeting: Targeting;
  selected_entrypoint: string;
  mobile_platform: BooleanLike;
  platform_directions: string[];
  platform_direction: string;
  entry_point_map_image: any; // base64 icon
  entry_point_x: number;
  entry_point_y: number;
  viewing: BooleanLike;
  is_calibrating: BooleanLike;
  sensors_online: BooleanLike;
  ship_pos_x: number;
  ship_pos_y: number;
  ship_dir: number;
  overmap_size: number;
  nearby_objects: NearbyTarget[];
  firing_solution: FiringSolution | null;
  dumbfire_mode: BooleanLike;
};

type FiringSolution = {
  pred_x: number;
  pred_y: number;
  bearing: number;
  dir: number;
  dir_name: string;
  in_arc: BooleanLike;
  intercept_time: number;
};

type Targeting = {
  ref: string;
  name: string;
  shiptype: string;
  distance: number;
  bearing: number;
};

const ZOOM_LEVELS = [3, 5, 7];

const TargetingRadar = (props: {
  zoomIndex: number;
  onZoomChange: (index: number) => void;
}) => {
  const { act, data } = useBackend<GunneryData>();
  const { zoomIndex, onZoomChange } = props;
  const radius = ZOOM_LEVELS[zoomIndex] ?? 5;
  const viewSize = 220;
  const center = viewSize / 2;
  const scale = viewSize / (radius * 2 + 1);

  const shipX = data.ship_pos_x ?? 0;
  const shipY = data.ship_pos_y ?? 0;

  const toSvgX = (wx: number) => center + (wx - shipX) * scale;
  const toSvgY = (wy: number) => center - (wy - shipY) * scale;

  const minGridX = Math.floor(shipX - radius - 0.5);
  const maxGridX = Math.ceil(shipX + radius + 0.5);
  const minGridY = Math.floor(shipY - radius - 0.5);
  const maxGridY = Math.ceil(shipY + radius + 0.5);

  const gridLines: ReactNode[] = [];
  for (let gx = minGridX; gx <= maxGridX; gx++) {
    const sx = toSvgX(gx - 0.5);
    gridLines.push(
      <line
        key={`vx-${gx}`}
        x1={sx}
        y1={0}
        x2={sx}
        y2={viewSize}
        stroke="#1b2a3d"
        strokeWidth="0.6"
      />,
    );
  }
  for (let gy = minGridY; gy <= maxGridY; gy++) {
    const sy = toSvgY(gy - 0.5);
    gridLines.push(
      <line
        key={`hy-${gy}`}
        x1={0}
        y1={sy}
        x2={viewSize}
        y2={sy}
        stroke="#1b2a3d"
        strokeWidth="0.6"
      />,
    );
  }

  const lockedTarget = data.nearby_objects?.find((obj) => obj.targeted);
  const solution = data.firing_solution;
  const isDumbfire = !!data.dumbfire_mode || !data.targeting;
  const arcColor =
    !isDumbfire && solution && !solution.in_arc ? '#ef5350' : '#3fb8af';
  const arcRadius = viewSize * 0.45;
  const arcRad = (45 * Math.PI) / 180;
  const arcX1 = center - arcRadius * Math.sin(arcRad);
  const arcY1 = center - arcRadius * Math.cos(arcRad);
  const arcX2 = center + arcRadius * Math.sin(arcRad);
  const arcY2 = center - arcRadius * Math.cos(arcRad);

  return (
    <Section
      title="Targeting Radar"
      buttons={
        <>
          <Button
            icon="crosshairs"
            color={data.viewing ? 'red' : undefined}
            content={data.viewing ? 'Grid Engaged' : 'View Grid'}
            onClick={() => act('viewing')}
          />
          <Button
            icon="search-plus"
            tooltip="Zoom In"
            disabled={zoomIndex <= 0}
            onClick={() => onZoomChange(Math.max(0, zoomIndex - 1))}
          />
          <Button
            icon="search-minus"
            tooltip="Zoom Out"
            disabled={zoomIndex >= ZOOM_LEVELS.length - 1}
            onClick={() =>
              onZoomChange(Math.min(ZOOM_LEVELS.length - 1, zoomIndex + 1))
            }
          />
        </>
      }
    >
      {!data.sensors_online && (
        <NoticeBox color="bad">SENSORS OFFLINE</NoticeBox>
      )}
      {!!data.is_calibrating && (
        <NoticeBox info>Calibrating targeting lock...</NoticeBox>
      )}
      <Box textAlign="center">
        <svg
          width="100%"
          height="220px"
          viewBox={`0 0 ${viewSize} ${viewSize}`}
          style={{ background: '#070d15', borderRadius: '4px' }}
        >
          {gridLines}

          {/* Overmap bounds */}
          {!!data.overmap_size && (
            <rect
              x={toSvgX(0.5)}
              y={toSvgY(data.overmap_size + 0.5)}
              width={data.overmap_size * scale}
              height={data.overmap_size * scale}
              fill="none"
              stroke="#8b2635"
              strokeWidth="1.2"
              strokeDasharray="4 2"
            />
          )}

          {/* Forward ±45° firing arc */}
          {!isDumbfire && (
            <path
              d={`M ${center} ${center} L ${arcX1} ${arcY1} A ${arcRadius} ${arcRadius} 0 0 1 ${arcX2} ${arcY2} Z`}
              fill={arcColor}
              fillOpacity={0.08}
              stroke={arcColor}
              strokeWidth="0.7"
              strokeDasharray="3 3"
              opacity={0.65}
              transform={`rotate(${data.ship_dir ?? 0} ${center} ${center})`}
            />
          )}

          {/* Lock-on & predicted intercept */}
          {lockedTarget && (
            <line
              x1={center}
              y1={center}
              x2={toSvgX(lockedTarget.x)}
              y2={toSvgY(lockedTarget.y)}
              stroke="#ef5350"
              strokeWidth="0.8"
              strokeDasharray="3 3"
              opacity={0.5}
            />
          )}
          {!isDumbfire && solution && (
            <>
              {lockedTarget && (
                <line
                  x1={toSvgX(lockedTarget.x)}
                  y1={toSvgY(lockedTarget.y)}
                  x2={toSvgX(solution.pred_x)}
                  y2={toSvgY(solution.pred_y)}
                  stroke="#ffd54f"
                  strokeWidth="0.9"
                  strokeDasharray="2 2"
                />
              )}
              <line
                x1={center}
                y1={center}
                x2={toSvgX(solution.pred_x)}
                y2={toSvgY(solution.pred_y)}
                stroke={solution.in_arc ? '#4caf50' : '#ef5350'}
                strokeWidth="1"
                strokeDasharray="4 2"
              />
              <g
                transform={`translate(${toSvgX(solution.pred_x)}, ${toSvgY(
                  solution.pred_y,
                )})`}
              >
                <title>
                  {`Predicted Intercept (${solution.dir_name}, ETA ${solution.intercept_time}s)`}
                </title>
                <circle
                  r={4.5}
                  fill="none"
                  stroke={solution.in_arc ? '#ffd54f' : '#ef5350'}
                  strokeWidth="1"
                />
                <line
                  x1={-5}
                  y1={0}
                  x2={5}
                  y2={0}
                  stroke={solution.in_arc ? '#ffd54f' : '#ef5350'}
                  strokeWidth="0.8"
                />
                <line
                  x1={0}
                  y1={-5}
                  x2={0}
                  y2={5}
                  stroke={solution.in_arc ? '#ffd54f' : '#ef5350'}
                  strokeWidth="0.8"
                />
              </g>
            </>
          )}

          {/* Clickable nearby objects */}
          {data.nearby_objects?.map((obj) => {
            if (
              Math.abs(obj.x - shipX) > radius + 0.5 ||
              Math.abs(obj.y - shipY) > radius + 0.5
            ) {
              return null;
            }
            const ox = toSvgX(obj.x);
            const oy = toSvgY(obj.y);
            const handleClick = () => act('target', { ref: obj.ref });

            return (
              <g
                key={obj.ref}
                transform={`translate(${ox}, ${oy})`}
                style={{ cursor: 'pointer' }}
                onClick={handleClick}
              >
                <title>
                  {`${capitalizeAll(obj.name)} (${obj.distance} click${obj.distance === 1 ? '' : 's'}) - Click to ${obj.targeted ? 'detarget' : 'lock'}`}
                </title>
                {!!obj.targeted && (
                  <circle
                    r={8}
                    fill="none"
                    stroke="#ef5350"
                    strokeWidth="1.2"
                    strokeDasharray="2 2"
                  />
                )}
                {obj.type === 'ship' && (
                  <>
                    <polygon
                      points="0,-5 4,4 -4,4"
                      fill={obj.landed ? '#8a9ba8' : '#f2a93b'}
                      stroke="#ffffff"
                      strokeWidth="0.5"
                      transform={`rotate(${obj.dir})`}
                    />
                    <text
                      x="0"
                      y="11"
                      textAnchor="middle"
                      fill={obj.targeted ? '#ef5350' : '#f2a93b'}
                      fontSize="6.5"
                    >
                      {obj.name}
                    </text>
                  </>
                )}
                {obj.type === 'sector' && (
                  <>
                    <circle
                      r={5}
                      fill="rgba(76, 175, 80, 0.25)"
                      stroke="#4caf50"
                      strokeWidth="1"
                    />
                    <text
                      x="0"
                      y="12"
                      textAnchor="middle"
                      fill={obj.targeted ? '#ef5350' : '#7be07f'}
                      fontSize="6.5"
                    >
                      {obj.name}
                    </text>
                  </>
                )}
                {obj.type === 'hazard' && (
                  <>
                    <polygon
                      points="0,-5 5,0 0,5 -5,0"
                      fill="rgba(239, 83, 80, 0.35)"
                      stroke="#ef5350"
                      strokeWidth="1"
                    />
                    <circle r={1.2} fill="#ef5350" />
                  </>
                )}
                {obj.type === 'object' && (
                  <circle r={3.5} fill="#b0bec5" />
                )}
              </g>
            );
          })}

          {/* Player ship */}
          <polygon
            points={`${center},${center - 7} ${center + 5},${center + 5} ${center},${center + 2} ${center - 5},${center + 5}`}
            fill="#5c83b0"
            stroke="#ffffff"
            strokeWidth="0.9"
            transform={`rotate(${data.ship_dir ?? 0} ${center} ${center})`}
          />

          {/* Cardinal labels */}
          <text x={center} y="9" textAnchor="middle" fill="#7c96b4" fontSize="8">
            N
          </text>
          <text
            x={center}
            y={viewSize - 4}
            textAnchor="middle"
            fill="#7c96b4"
            fontSize="8"
          >
            S
          </text>
          <text
            x={viewSize - 6}
            y={center + 3}
            textAnchor="middle"
            fill="#7c96b4"
            fontSize="8"
          >
            E
          </text>
          <text x="6" y={center + 3} textAnchor="middle" fill="#7c96b4" fontSize="8">
            W
          </text>
        </svg>
        <Box fontSize="0.85em" color="label" mt={0.5}>
          Click a contact on the radar to lock on | Range: ±{radius} sectors
        </Box>
      </Box>
    </Section>
  );
};

const LockOnSection = () => {
  const { act, data } = useBackend<GunneryData>();
  if (!data.targeting) {
    return (
      <Section title="Targeting Information">
        <Box bold>No target designated.</Box>
        {!!data.nearby_objects?.length && (
          <Box mt={1}>
            <Box color="label" mb={0.5}>
              Nearby Contacts:
            </Box>
            {data.nearby_objects.slice(0, 6).map((obj) => (
              <Button
                key={obj.ref}
                icon={obj.type === 'hazard' ? 'exclamation-triangle' : 'crosshairs'}
                content={`${capitalizeAll(obj.name)} (${obj.distance})`}
                disabled={!!data.is_calibrating}
                mr={0.5}
                mb={0.5}
                onClick={() => act('target', { ref: obj.ref })}
              />
            ))}
          </Box>
        )}
      </Section>
    );
  }

  return (
    <Section
      title="Lock-On Information"
      buttons={
        <Button
          icon="times"
          color="red"
          content="Clear Lock"
          onClick={() => act('detarget')}
        />
      }
    >
      <LabeledList>
        <LabeledList.Item label="Target">
          {capitalizeAll(data.targeting.name)}
        </LabeledList.Item>
        <LabeledList.Item label="Type">{data.targeting.shiptype}</LabeledList.Item>
        <LabeledList.Item label="Distance">
          {data.targeting.distance} click(s)
        </LabeledList.Item>
        <LabeledList.Item label="Bearing">
          {data.targeting.bearing}°
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const canFireConsole = (data: GunneryData): boolean => {
  if (!data.cannon) {
    return false;
  }
  const useDumbfire = !!data.dumbfire_mode || !data.targeting;
  if (useDumbfire) {
    return true;
  }
  return Boolean(
    data.targeting &&
      data.selected_entrypoint &&
      data.firing_solution?.in_arc,
  );
};

const WeaponrySection = () => {
  const { act, data } = useBackend<GunneryData>();
  const gunNames = (data.guns || []).map((gun) => capitalizeAll(gun.name));
  const cannonName = data.cannon ? capitalizeAll(data.cannon.name) : '';
  const cannonCaliber = data.cannon ? capitalizeAll(data.cannon.caliber) : '';
  const useDumbfire = !!data.dumbfire_mode || !data.targeting;
  const solution = data.firing_solution;
  const fireReady = canFireConsole(data);

  return (
    <Section
      title="Weaponry Control"
      buttons={
        <Button
          icon={useDumbfire ? 'bolt' : 'crosshairs'}
          color={useDumbfire ? 'amber' : 'blue'}
          content={useDumbfire ? 'Mode: Dumbfire' : 'Mode: Solution'}
          disabled={!data.targeting}
          tooltip={
            data.targeting
              ? 'Toggle between Predicted Firing Solution and Dumbfire'
              : 'Lock a target to use Firing Solution mode'
          }
          onClick={() => act('toggle_dumbfire')}
        />
      }
    >
      <Dropdown
        options={gunNames}
        width="100%"
        displayText={cannonName}
        selected={cannonName}
        onSelected={(value) => act('select_gun', { gun: value })}
      />
      {data.cannon && (
        <Section mt={1}>
          <LabeledList>
            <LabeledList.Item label="Type">{cannonName}</LabeledList.Item>
            <LabeledList.Item label="Caliber">{cannonCaliber}</LabeledList.Item>
            <LabeledList.Item label="Loaded">
              {data.cannon.ammunition}
            </LabeledList.Item>
            <LabeledList.Item label="Ammunition Type">
              {data.cannon.ammunition_type}
            </LabeledList.Item>
            {!useDumbfire && solution && (
              <LabeledList.Item
                label="Solution"
                color={solution.in_arc ? 'good' : 'bad'}
              >
                {solution.in_arc
                  ? `IN ARC (${solution.dir_name}, ETA ${solution.intercept_time}s)`
                  : `OUT OF ARC (${solution.bearing}° — Turn within ±45°)`}
              </LabeledList.Item>
            )}
            {useDumbfire && (
              <LabeledList.Item label="Firing Mode" color="average">
                Dumbfire (Ship Bow / Platform Heading)
              </LabeledList.Item>
            )}
          </LabeledList>
          <Button
            mt={1}
            width="100%"
            textAlign="center"
            color="red"
            icon="exclamation-triangle"
            content={useDumbfire ? 'DUMBFIRE [SPACE]' : 'FIRE [SPACE]'}
            disabled={!fireReady}
            onClick={() => act('fire')}
          />
        </Section>
      )}
    </Section>
  );
};

const CalibrationSection = () => {
  const { act, data } = useBackend<GunneryData>();
  const { entry_points, z_levels, platform_directions } = data;

  if (!data.targeting) {
    return null;
  }

  return (
    <>
      <Section title="Targeting Calibration">
        <Dropdown
          options={entry_points}
          displayText={data.selected_entrypoint}
          width="100%"
          selected={data.selected_entrypoint}
          onSelected={(value) =>
            act('select_entrypoint', { entrypoint: value })
          }
        />
        {data.z_levels && (
          <Section mt={1}>
            <Box bold>Deck Filter</Box>
            <Dropdown
              options={z_levels}
              displayText={data.selected_z}
              width="100%"
              selected={data.selected_z.toString()}
              onSelected={(value) => act('select_z', { z: value })}
            />
          </Section>
        )}
        {!!data.mobile_platform && (
          <Section mt={1}>
            <Dropdown
              options={platform_directions}
              displayText={data.platform_direction}
              width="100%"
              selected={data.platform_direction}
              onSelected={(value) => act('platform_direction', { dir: value })}
            />
          </Section>
        )}
      </Section>
      <Section title="Scan">
        {MinimapView({
          map_image: data.entry_point_map_image,
          x: data.entry_point_x,
          y: data.entry_point_y,
        })}
      </Section>
    </>
  );
};

export const Gunnery = (props) => {
  const { act, data } = useBackend<GunneryData>();
  const [zoomIndex, setZoomIndex] = useState(1);
  const stateRef = useRef({ act, data });
  stateRef.current = { act, data };

  function handleKeyDown(evt: KeyEvent) {
    if (evt.hasModifierKeys()) {
      return;
    }

    const { act: currentAct, data: currentData } = stateRef.current;

    if (evt.code === KEY_SPACE) {
      evt.event.preventDefault();
      if (!evt.repeat && canFireConsole(currentData)) {
        currentAct('fire');
      }
    } else if (evt.code === KEY_ESCAPE) {
      evt.event.preventDefault();
      if (!evt.repeat) {
        suspendStart();
      }
    }
  }

  return (
    <Window theme="zavodskoi">
      <KeyListener onKeyDown={handleKeyDown} />
      <Window.Content scrollable>
        <Table>
          <Table.Row>
            <Table.Cell width="50%" verticalAlign="top">
              <TargetingRadar
                zoomIndex={zoomIndex}
                onZoomChange={setZoomIndex}
              />
              <LockOnSection />
            </Table.Cell>
            <Table.Cell width="50%" verticalAlign="top">
              <WeaponrySection />
              <CalibrationSection />
            </Table.Cell>
          </Table.Row>
        </Table>
      </Window.Content>
    </Window>
  );
};
