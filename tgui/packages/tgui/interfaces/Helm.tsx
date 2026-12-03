import { type ReactNode, useRef, useState } from 'react';
import {
  Box,
  Button,
  KeyListener,
  Section,
  Table,
} from 'tgui-core/components';
import type { KeyEvent } from 'tgui-core/events';
import {
  KEY_A,
  KEY_D,
  KEY_E,
  KEY_ESCAPE,
  KEY_Q,
  KEY_S,
  KEY_W,
} from 'tgui-core/keycodes';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { suspendStart } from '../events/handlers/suspense';
import { NtosWindow } from '../layouts';

export type HelmData = {
  sector: string;
  sector_info: string;
  landed: string;
  ship_coord_x: number;
  ship_coord_y: number;
  ship_pos_x: number;
  ship_pos_y: number;
  overmap_size: number;
  dest: BooleanLike;
  autopilot_x: number;
  autopilot_y: number;
  speedlimit: string;
  accel: number;
  heading: number;
  direction: number;
  autopilot: BooleanLike;
  manual_control: BooleanLike;
  canburn: BooleanLike;
  cancombatroll: BooleanLike;
  cancombatturn: BooleanLike;
  accellimit: number;
  speed: number;
  ship_speed_x: number;
  ship_speed_y: number;
  ETAnext: number;
  locations: Location[];
  nearby_objects: NearbyObject[];
};

type NearbyObject = {
  name: string;
  x: number;
  y: number;
  type: 'ship' | 'sector' | 'hazard' | 'object';
  dir: number;
  landed: BooleanLike;
};

type Location = {
  name: string;
  x: number;
  y: number;
  reference: string;
};

type ManualControlProps = {
  children: ReactNode;
  label: string;
};

const ManualControl = (props: ManualControlProps) => {
  const { children, label } = props;

  return (
    <Box
      textAlign="center"
      p={1}
      style={{
        alignItems: 'center',
        background: 'rgba(255, 255, 255, 0.035)',
        border: '1px solid rgba(255, 255, 255, 0.18)',
        borderRadius: '4px',
        boxShadow: 'inset 0 0 0 1px rgba(0, 0, 0, 0.18)',
        display: 'flex',
        flexDirection: 'column',
        gap: '0.35rem',
        minWidth: 0,
        minHeight: '5.75rem',
      }}
    >
      <Box
        bold
        lineHeight={1.15}
        minHeight="2.4em"
        style={{
          alignItems: 'flex-end',
          display: 'flex',
          justifyContent: 'center',
          maxWidth: '8em',
          overflowWrap: 'break-word',
        }}
      >
        {label}
      </Box>
      {children}
    </Box>
  );
};

const bearing_unbounded = (x, y) => {
  let res = 0;
  res = Math.atan2(x, y); // radians
  res = (res * 180) / 3.14; // convert to degrees
  res = (res + 360.0) % 360.0;
  res = Math.round(res);
  return res;
};

const FlightSection = (act, data) => (
  <Section title="Flight Data">
    <Table>
      <Table.Row>
        <Table.Cell>ETA to next grid:</Table.Cell>
        <Table.Cell>{data.ETAnext}</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Speed:</Table.Cell>
        <Table.Cell>{data.speed} Gm/h</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Acceleration:</Table.Cell>
        <Table.Cell>{data.accel} Gm/h</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Heading:</Table.Cell>
        <Table.Cell>
          {bearing_unbounded(data.ship_speed_x, data.ship_speed_y)}°
        </Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Direction:</Table.Cell>
        <Table.Cell>{data.direction}°</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Acceleration limiter:</Table.Cell>
        <Table.Cell>
          <Button
            content={`${data.accellimit} Gm/h`}
            onClick={() => act('accellimit', { accellimit: 9 })}
          />
        </Table.Cell>
      </Table.Row>
    </Table>
  </Section>
);

const BearingsSection = (act, data) => (
  <Section title="Heading and Direction">
    <Box textAlign="center">
      <svg height={100} width={100} viewBox="0 0 100 100">
        <rect width="100" height="100" />
        {data.speed ? (
          <polygon
            points="50,25 70,70 30,70"
            fill="#3e6189"
            transform={
              'rotate(' +
              bearing_unbounded(data.ship_speed_x, data.ship_speed_y) +
              ' 50 50)'
            }
          />
        ) : (
          ''
        )}
        <polygon
          points="50,35 60,60 40,60"
          fill="#5c83b0"
          stroke="white"
          stroke-width="1"
          transform={`rotate(${data.direction} 50 50)`}
        />
        <text
          x="50"
          y="10"
          text-anchor="middle"
          fill="white"
          transform={'rotate(0 50 50)'}
        >
          0
        </text>
        <text
          x="50"
          y="5"
          text-anchor="middle"
          fill="white"
          transform={'rotate(45 50 50)'}
        >
          45
        </text>
        <text
          x="50"
          y="10"
          text-anchor="middle"
          fill="white"
          transform={'rotate(90 50 50)'}
        >
          90
        </text>
        <text
          x="50"
          y="5"
          text-anchor="middle"
          fill="white"
          transform={'rotate(135 50 50)'}
        >
          135
        </text>
        <text
          x="50"
          y="10"
          text-anchor="middle"
          fill="white"
          transform={'rotate(180 50 50)'}
        >
          180
        </text>
        <text
          x="50"
          y="5"
          text-anchor="middle"
          fill="white"
          transform={'rotate(225 50 50)'}
        >
          225
        </text>
        <text
          x="50"
          y="10"
          text-anchor="middle"
          fill="white"
          transform={'rotate(270 50 50)'}
        >
          270
        </text>
        <text
          x="50"
          y="5"
          text-anchor="middle"
          fill="white"
          transform={'rotate(315 50 50)'}
        >
          315
        </text>
      </svg>
      <svg height={20} width={20} />
      <svg height={100} width={100} viewBox="0 0 100 100">
        <rect width="100" height="100" />
        <text x="50" y="10" text-anchor="middle" fill="white">
          N
        </text>
        <text x="50" y="25" text-anchor="middle" fill="white">
          {data.ship_speed_y}
        </text>
        <text x="95" y="43" text-anchor="end" fill="white">
          {data.ship_speed_x} E
        </text>
        <text x="50" y="95" text-anchor="middle" fill="white">
          S
        </text>
        <text x="50" y="80" text-anchor="middle" fill="white">
          {-data.ship_speed_y}
        </text>
        <text x="5" y="57" text-anchor="start" fill="white">
          W {-data.ship_speed_x}
        </text>
      </svg>
    </Box>
  </Section>
);

const ManualSection = (act, data) => (
  <Section title="Manual control">
    <Box
      mb={1}
      style={{
        display: 'grid',
        gap: '0.75rem',
        gridTemplateColumns: 'repeat(3, minmax(0, 1fr))',
      }}
    >
      <ManualControl label="Roll Port">
        <Button
          icon="angle-double-left"
          color="red"
          tooltip="Q"
          disabled={!data.cancombatroll}
          onClick={() => act('roll', { roll: 8 })}
        />
      </ManualControl>
      <ManualControl label="Burn / Forward">
        <Button
          icon="arrow-up"
          tooltip="W"
          disabled={!data.canburn}
          onClick={() => act('move', { move: 1 })}
        />
      </ManualControl>
      <ManualControl label="Roll Starboard">
        <Button
          icon="angle-double-right"
          color="red"
          tooltip="E"
          disabled={!data.cancombatroll}
          onClick={() => act('roll', { roll: 4 })}
        />
      </ManualControl>
      <ManualControl label="Turn Left">
        <Button
          icon="undo"
          tooltip="A"
          disabled={!data.cancombatturn}
          onClick={() => act('turn', { turn: 8 })}
        />
      </ManualControl>
      <ManualControl label="Inertial Dampener">
        <Button
          icon="stop"
          tooltip="S"
          disabled={!data.canburn || data.speed === 0}
          onClick={() => act('brake', { move: 1 })}
        />
      </ManualControl>
      <ManualControl label="Turn Right">
        <Button
          icon="redo"
          tooltip="D"
          disabled={!data.cancombatturn}
          onClick={() => act('turn', { turn: 4 })}
        />
      </ManualControl>
    </Box>
    <Button
      content={`Manual Control ${data.manual_control ? 'Engaged' : 'Disengaged'}`}
      width="100%"
      icon="cog"
      iconSpin={!!data.manual_control}
      onClick={() => act('manual', { manual: true })}
    />
  </Section>
);

const AutopilotSection = (act, data) => (
  <Section title="Autopilot">
    <Table>
      <Table.Row>
        <Table.Cell>Target:</Table.Cell>
        <Table.Cell>
          {data.dest ? (
            <>
              <Button
                width="25%"
                content={data.autopilot_x}
                onClick={() => act('setx', { setx: true })}
              />
              <Button
                width="25%"
                content={data.autopilot_y}
                onClick={() => act('sety', { sety: true })}
              />
            </>
          ) : (
            <Button
              width="100%"
              content="None"
              onClick={() => {
                act('setx', { setx: true });
                act('sety', { sety: true });
              }}
            />
          )}
        </Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Speed limit:</Table.Cell>
        <Table.Cell>
          <Button
            width="100%"
            content={`${data.speedlimit} Gm/h`}
            onClick={() => act('speedlimit', { speedlimit: true })}
          />
        </Table.Cell>
      </Table.Row>
    </Table>
    <Button
      content={`Autopilot ${data.autopilot ? 'Engaged' : 'Disengaged'}`}
      width="100%"
      icon="cog"
      iconSpin={!!data.autopilot}
      disabled={!data.dest}
      onClick={() => act('apilot', { apilot: true })}
    />
  </Section>
);

const NavSection = (act, data) => (
  <Section title="Navigation Data">
    <Table>
      <Table.Row>
        <Table.Cell>Location:</Table.Cell>
        <Table.Cell>{data.sector}</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Coordinates:</Table.Cell>
        <Table.Cell>
          {data.ship_coord_x} : {data.ship_coord_y}
        </Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Scan data:</Table.Cell>
        <Table.Cell>{data.sector_info}</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Status:</Table.Cell>
        <Table.Cell>{data.landed}</Table.Cell>
      </Table.Row>{' '}
    </Table>
  </Section>
);

const PosSection = (act, data) => (
  <Section title="Saved Positions">
    <Table>
      {data.locations?.length ? (
        <>
          <Table.Row header>
            <Table.Cell>Name</Table.Cell>
            <Table.Cell>Coordinates</Table.Cell>
            <Table.Cell>Actions</Table.Cell>
          </Table.Row>
          {data.locations.map((location) => (
            <Table.Row key={location.name}>
              <Table.Cell>{location.name}</Table.Cell>
              <Table.Cell>
                {location.x} : {location.y}
              </Table.Cell>
              <Table.Cell>
                <Button
                  icon="eraser"
                  content="Remove"
                  onClick={() => act('remove', { remove: location.reference })}
                />
              </Table.Cell>
            </Table.Row>
          ))}
        </>
      ) : (
        ''
      )}
    </Table>
    <Table width={0}>
      <Table.Row>
        <Table.Cell>
          <Button
            icon="save"
            content="Save current position"
            disabled={!data.canburn}
            onClick={() => act('add', { add: 'current' })}
          />
        </Table.Cell>
        <Table.Cell>
          <Button
            icon="file"
            content="Add new entry"
            disabled={!data.canburn}
            onClick={() => act('add', { add: 'new' })}
          />
        </Table.Cell>
      </Table.Row>
    </Table>
  </Section>
);

const ZOOM_LEVELS = [3, 5, 7, 10];

const OvermapSection = (props: {
  data: HelmData;
  zoomIndex: number;
  onZoomChange: (index: number) => void;
}) => {
  const { data, zoomIndex, onZoomChange } = props;
  const radius = ZOOM_LEVELS[zoomIndex] ?? 5;
  const viewSize = 220;
  const center = viewSize / 2;
  const scale = viewSize / (radius * 2 + 1);

  const shipX = data.ship_pos_x ?? data.ship_coord_x;
  const shipY = data.ship_pos_y ?? data.ship_coord_y;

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

  const nearbySectorCoords = new Set(
    (data.nearby_objects || [])
      .filter((o) => o.type === 'sector')
      .map((o) => `${Math.round(o.x)},${Math.round(o.y)}`),
  );

  const headingDeg = bearing_unbounded(data.ship_speed_x, data.ship_speed_y);
  const velocityLength = Math.min(data.speed * 0.4, 32);

  return (
    <Section
      title="Overmap Radar"
      buttons={
        <>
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

          {/* Known waypoints / sectors */}
          {data.locations
            ?.filter(
              (loc) =>
                !nearbySectorCoords.has(`${Math.round(loc.x)},${Math.round(loc.y)}`) &&
                Math.abs(loc.x - shipX) <= radius + 0.5 &&
                Math.abs(loc.y - shipY) <= radius + 0.5,
            )
            .map((loc) => {
              const lx = toSvgX(loc.x);
              const ly = toSvgY(loc.y);
              return (
                <g key={`wp-${loc.name}`} transform={`translate(${lx}, ${ly})`}>
                  <polygon
                    points="0,-4 4,0 0,4 -4,0"
                    fill="none"
                    stroke="#3fb8af"
                    strokeWidth="1"
                  />
                  <text
                    x="0"
                    y="10"
                    textAnchor="middle"
                    fill="#3fb8af"
                    fontSize="6.5"
                  >
                    {loc.name}
                  </text>
                </g>
              );
            })}

          {/* Autopilot destination */}
          {!!data.dest && (
            <>
              <line
                x1={center}
                y1={center}
                x2={toSvgX(data.autopilot_x)}
                y2={toSvgY(data.autopilot_y)}
                stroke="#49a6d8"
                strokeWidth="0.8"
                strokeDasharray="3 3"
                opacity={0.7}
              />
              <g
                transform={`translate(${toSvgX(data.autopilot_x)}, ${toSvgY(
                  data.autopilot_y,
                )})`}
              >
                <circle
                  r={5}
                  fill="none"
                  stroke="#49a6d8"
                  strokeWidth="1"
                  strokeDasharray="2 1"
                />
                <text
                  x="0"
                  y="-7"
                  textAnchor="middle"
                  fill="#49a6d8"
                  fontSize="6"
                >
                  AP ({data.autopilot_x}:{data.autopilot_y})
                </text>
              </g>
            </>
          )}

          {/* Nearby overmap objects */}
          {data.nearby_objects?.map((obj, idx) => {
            if (
              Math.abs(obj.x - shipX) > radius + 0.5 ||
              Math.abs(obj.y - shipY) > radius + 0.5
            ) {
              return null;
            }
            const ox = toSvgX(obj.x);
            const oy = toSvgY(obj.y);
            if (obj.type === 'ship') {
              const color = obj.landed ? '#8a9ba8' : '#f2a93b';
              return (
                <g key={`obj-${idx}`} transform={`translate(${ox}, ${oy})`}>
                  <polygon
                    points="0,-5 4,4 -4,4"
                    fill={color}
                    stroke="#ffffff"
                    strokeWidth="0.5"
                    transform={`rotate(${obj.dir})`}
                  />
                  <text
                    x="0"
                    y="11"
                    textAnchor="middle"
                    fill={color}
                    fontSize="6.5"
                  >
                    {obj.name}
                  </text>
                </g>
              );
            }
            if (obj.type === 'sector') {
              return (
                <g key={`obj-${idx}`} transform={`translate(${ox}, ${oy})`}>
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
                    fill="#7be07f"
                    fontSize="6.5"
                  >
                    {obj.name}
                  </text>
                </g>
              );
            }
            if (obj.type === 'hazard') {
              return (
                <g key={`obj-${idx}`} transform={`translate(${ox}, ${oy})`}>
                  <title>{obj.name}</title>
                  <polygon
                    points="0,-5 5,0 0,5 -5,0"
                    fill="rgba(239, 83, 80, 0.35)"
                    stroke="#ef5350"
                    strokeWidth="1"
                  />
                  <circle r={1.2} fill="#ef5350" />
                </g>
              );
            }
            return (
              <g key={`obj-${idx}`} transform={`translate(${ox}, ${oy})`}>
                <circle r={3} fill="#b0bec5" />
                <text
                  x="0"
                  y="10"
                  textAnchor="middle"
                  fill="#b0bec5"
                  fontSize="6.5"
                >
                  {obj.name}
                </text>
              </g>
            );
          })}

          {/* Ship velocity vector */}
          {data.speed > 0 && (
            <line
              x1={center}
              y1={center}
              x2={center}
              y2={center - velocityLength}
              stroke="#3fb8af"
              strokeWidth="1.2"
              strokeDasharray="2 2"
              transform={`rotate(${headingDeg} ${center} ${center})`}
            />
          )}

          {/* Player ship */}
          <polygon
            points={`${center},${center - 7} ${center + 5},${center + 5} ${center},${center + 2} ${center - 5},${center + 5}`}
            fill="#5c83b0"
            stroke="#ffffff"
            strokeWidth="0.9"
            transform={`rotate(${data.direction} ${center} ${center})`}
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
          Pos: {shipX.toFixed(1)}, {shipY.toFixed(1)} | Range: ±{radius} sectors
        </Box>
      </Box>
    </Section>
  );
};

export const Helm = (props) => {
  const { act, data } = useBackend<HelmData>();
  const [zoomIndex, setZoomIndex] = useState(1);
  const stateRef = useRef({ act, data });
  stateRef.current = { act, data };

  function handleKeyDown(evt: KeyEvent) {
    if (evt.hasModifierKeys()) {
      return;
    }

    const { act: currentAct, data: currentData } = stateRef.current;

    switch (evt.code) {
      case KEY_W:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.canburn) {
          currentAct('move', { move: 1 });
        }
        break;
      case KEY_S:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.canburn && currentData.speed !== 0) {
          currentAct('brake', { move: 1 });
        }
        break;
      case KEY_A:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.cancombatturn) {
          currentAct('turn', { turn: 8 });
        }
        break;
      case KEY_D:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.cancombatturn) {
          currentAct('turn', { turn: 4 });
        }
        break;
      case KEY_Q:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.cancombatroll) {
          currentAct('roll', { roll: 8 });
        }
        break;
      case KEY_E:
        evt.event.preventDefault();
        if (!evt.repeat && currentData.cancombatroll) {
          currentAct('roll', { roll: 4 });
        }
        break;
      case KEY_ESCAPE:
        evt.event.preventDefault();
        if (!evt.repeat) {
          suspendStart();
        }
        break;
    }
  }

  return (
    <NtosWindow resizable>
      <KeyListener onKeyDown={handleKeyDown} />
      <NtosWindow.Content scrollable>
        <Table>
          <Table.Row>
            <Table.Cell width="50%">{ManualSection(act, data)}</Table.Cell>
            <Table.Cell width="50%">
              <OvermapSection
                data={data}
                zoomIndex={zoomIndex}
                onZoomChange={setZoomIndex}
              />
            </Table.Cell>
          </Table.Row>
          <Table.Row>
            <Table.Cell width="50%">{FlightSection(act, data)}</Table.Cell>
            <Table.Cell width="50%">{BearingsSection(act, data)}</Table.Cell>
          </Table.Row>
          <Table.Row>
            <Table.Cell width="50%">{AutopilotSection(act, data)}</Table.Cell>
            <Table.Cell width="50%">{NavSection(act, data)}</Table.Cell>
          </Table.Row>
        </Table>
        {PosSection(act, data)}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
