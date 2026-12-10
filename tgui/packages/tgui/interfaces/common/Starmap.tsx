import { useEffect, useMemo, useRef, useState } from 'react';
import { Box, Button, Section, Stack, Table } from 'tgui-core/components';
import { resolveAsset } from '../../assets';

/** [x, y] in light-years. Tau Ceti is [0, 0], +x is east, +y is galactic north. */
export type Vec2 = [number, number];

export type StarmapPoi = {
  id: string;
  name: string;
  /** 'planet' | 'star' | 'station' | 'area' */
  type: string;
  pos: Vec2;
  /** For star systems, the system's capital world. */
  planet?: string;
  /** National capital, drawn as a star. A number when it comes through DM. */
  capital?: boolean | number;
  region?: string;
  desc?: string;
};

/** A travel route between POIs. */
export type StarmapLane = {
  /** POI id. */
  from: string;
  /** POI id, or a position for routes leading off the map. */
  to: string | Vec2;
  /** 'warp' (default) | 'frontier' | 'bluespace' | 'gate' */
  type?: string;
};

/** An image placed on the map, like the background or a region emblem. */
export type StarmapImage = {
  /** Path from the repo root; sent to the UI as an asset named after the file. */
  image: string;
  /** Top-left corner, in LY. */
  x: number;
  y: number;
  /** Size, in LY. */
  width: number;
  height: number;
  opacity?: number;
};

export type StarmapRegion = {
  id: string;
  name: string;
  color: string;
  label_at?: Vec2;
  points: Vec2[];
  /** Filled with diagonal stripes instead of a flat fill, e.g. for contested space. */
  hatch?: boolean;
  /** White on transparent svg, drawn faded out over the region. */
  emblem?: StarmapImage;
};

/** Darkness over parts of the map, e.g. its edges and uncharted space. */
export type StarmapVignette = {
  /** Darkens everything between `from` and `to` LY from the origin, up to `opacity`. */
  edge?: { from: number; to: number; opacity: number };
  /** Dark patches: at `opacity` within `inner` LY of `pos`, fading out by `outer` LY. */
  voids?: { pos: Vec2; inner: number; outer: number; opacity: number }[];
};

export type StarmapData = {
  grid: {
    spacing: number;
    major_every: number;
    rings: number[];
    extent: number;
  };
  background?: StarmapImage;
  regions: StarmapRegion[];
  pois: StarmapPoi[];
  lanes?: StarmapLane[];
  vignette?: StarmapVignette;
};

type StarmapProps = {
  starmap: StarmapData;
  /** Current position of the viewer, in LY. */
  position: Vec2;
  /** Height of the map viewport, in px. */
  height?: number;
};

type PoiWithDistance = StarmapPoi & { distance: number };

const MIN_ZOOM = 0.8;
const MAX_ZOOM = 16;
const ZOOM_STEP = 1.25;
/** How many nearest POIs get a distance line drawn to them. */
const NEAREST_LINES = 3;

const COLOR_GRID_MINOR = 'rgba(90, 120, 200, 0.18)';
const COLOR_GRID_MAJOR = 'rgba(110, 150, 230, 0.35)';
const COLOR_RING = 'rgba(200, 210, 255, 0.45)';
const COLOR_LABEL = '#8fd8ff';
const COLOR_AREA = '#8dff9a';
const COLOR_POSITION = '#ff5a4a';
const COLOR_SELECTED = '#ffe25a';

const distance = (a: Vec2, b: Vec2) => Math.hypot(a[0] - b[0], a[1] - b[1]);

const formatCoords = (pos: Vec2) =>
  `${pos[0].toFixed(1)}, ${pos[1].toFixed(1)}`;

/** Ray casting point-in-polygon test. */
const pointInPolygon = (point: Vec2, polygon: Vec2[]) => {
  let inside = false;
  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    const [xi, yi] = polygon[i];
    const [xj, yj] = polygon[j];
    if (
      yi > point[1] !== yj > point[1] &&
      point[0] < ((xj - xi) * (point[1] - yi)) / (yj - yi) + xi
    ) {
      inside = !inside;
    }
  }
  return inside;
};

/** Closed polygon through the points, as an SVG path (y flipped so north is up). */
const polygonPath = (points: Vec2[]) =>
  `M ${points.map(([x, y]) => `${x} ${-y}`).join(' L ')} Z`;

/** Stroke color, opacity and dash pattern (in screen px) of each lane type. */
const LANE_STYLES: Record<
  string,
  { color: string; opacity: number; dash?: number[] }
> = {
  warp: { color: '#c8d7ff', opacity: 0.3 },
  frontier: { color: '#c8d7ff', opacity: 0.22, dash: [4, 3] },
  bluespace: { color: '#466eff', opacity: 0.75, dash: [4, 3] },
  gate: { color: '#5a96ff', opacity: 0.85 },
};

/** Five-pointed star polygon points around (x, y), for capitals. */
const starPoints = (x: number, y: number, outer: number, inner: number) =>
  Array.from({ length: 10 }, (_, i) => {
    const r = i % 2 ? inner : outer;
    const angle = (Math.PI / 5) * i - Math.PI / 2;
    return `${x + r * Math.cos(angle)},${y + r * Math.sin(angle)}`;
  }).join(' ');

/** Arrowhead barbs at `to`, pointing away from `from`, as an SVG path. y is flipped. */
const arrowPath = (from: Vec2, to: Vec2, size: number) => {
  const [x0, y0, x1, y1] = [from[0], -from[1], to[0], -to[1]];
  const length = Math.hypot(x1 - x0, y1 - y0) || 1;
  const [ux, uy] = [(x1 - x0) / length, (y1 - y0) / length];
  const [cos, sin] = [Math.cos(Math.PI / 6), Math.sin(Math.PI / 6)];
  return [-1, 1]
    .map((side) => {
      const bx = -(ux * cos - uy * sin * side) * size;
      const by = -(uy * cos + ux * sin * side) * size;
      return `M ${x1} ${y1} L ${x1 + bx} ${y1 + by}`;
    })
    .join(' ');
};

/** Default opacity of region emblems. */
const EMBLEM_OPACITY = 0.25;

/** Images are sent to the UI as assets named after their file. See `starmap_asset_name()` in DM. */
const imageAsset = (path: string) =>
  resolveAsset(path.substring(path.lastIndexOf('/') + 1));

/** Renders a map image; y is flipped so north is up. */
const MapImage = (props: { image: StarmapImage; opacity: number }) => {
  const { image, opacity } = props;
  return (
    <image
      href={imageAsset(image.image)}
      x={image.x}
      y={-image.y}
      width={image.width}
      height={image.height}
      opacity={opacity}
      preserveAspectRatio="none"
      style={{ pointerEvents: 'none' }}
    />
  );
};

const centroid = (points: Vec2[]): Vec2 => [
  points.reduce((sum, p) => sum + p[0], 0) / points.length,
  points.reduce((sum, p) => sum + p[1], 0) / points.length,
];

/**
 * Gradient stops for black fading from `opacityAt0` at `from` to `opacityAt1` at `to`,
 * as fractions of `radius`. Smoothstepped, same as the bapi renderer.
 */
const vignetteStops = (
  from: number,
  to: number,
  radius: number,
  opacityAt0: number,
  opacityAt1: number,
) =>
  [0, 0.25, 0.5, 0.75, 1].map((t) => {
    const eased = t * t * (3 - 2 * t);
    return (
      <stop
        key={t}
        offset={(from + (to - from) * t) / radius}
        stopColor="#000"
        stopOpacity={opacityAt0 + (opacityAt1 - opacityAt0) * eased}
      />
    );
  });

/** Darkness over the edges of the map and uncharted space. */
const Vignette = (props: { vignette: StarmapVignette; extent: number }) => {
  const { vignette, extent } = props;
  const { edge, voids = [] } = vignette;
  // Far enough to cover the view when zoomed all the way out.
  const cover = extent * 4;
  return (
    <g style={{ pointerEvents: 'none' }}>
      <defs>
        {edge && (
          <radialGradient
            id="starmap-vignette-edge"
            gradientUnits="userSpaceOnUse"
            cx={0}
            cy={0}
            r={edge.to}
          >
            {vignetteStops(edge.from, edge.to, edge.to, 0, edge.opacity)}
          </radialGradient>
        )}
        {voids.map((v, i) => (
          <radialGradient
            key={i}
            id={`starmap-vignette-void-${i}`}
            gradientUnits="userSpaceOnUse"
            cx={v.pos[0]}
            cy={-v.pos[1]}
            r={v.outer}
          >
            {vignetteStops(v.inner, v.outer, v.outer, v.opacity, 0)}
          </radialGradient>
        ))}
      </defs>
      {edge && (
        <rect
          x={-cover}
          y={-cover}
          width={2 * cover}
          height={2 * cover}
          fill="url(#starmap-vignette-edge)"
        />
      )}
      {voids.map((v, i) => (
        <circle
          key={i}
          cx={v.pos[0]}
          cy={-v.pos[1]}
          r={v.outer}
          fill={`url(#starmap-vignette-void-${i})`}
        />
      ))}
    </g>
  );
};

/** Deterministic background starfield, so it doesn't flicker between renders. */
const makeStarfield = (extent: number, count: number) => {
  let seed = 1337;
  const rand = () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
  const stars: { x: number; y: number; r: number; o: number }[] = [];
  for (let i = 0; i < count; i++) {
    stars.push({
      x: (rand() * 2 - 1) * extent,
      y: (rand() * 2 - 1) * extent,
      r: 0.04 + rand() * 0.12,
      o: 0.2 + rand() * 0.6,
    });
  }
  return stars;
};

/** Grid lines, merged into one path per line weight. */
const makeGrid = (extent: number, spacing: number, majorEvery: number) => {
  let minor = '';
  let major = '';
  const steps = Math.floor(extent / spacing);
  for (let i = -steps; i <= steps; i++) {
    const v = i * spacing;
    const line = `M ${v} ${-extent} V ${extent} M ${-extent} ${v} H ${extent} `;
    if (i % majorEvery === 0) {
      major += line;
    } else {
      minor += line;
    }
  }
  return { minor, major };
};

export const Starmap = (props: StarmapProps) => {
  const { starmap, position, height = 520 } = props;
  const { grid, regions, pois, background, lanes = [], vignette } = starmap;
  const extent = grid.extent;

  const [center, setCenter] = useState<Vec2>(position);
  const [zoom, setZoom] = useState(1);
  const [selectedId, setSelectedId] = useState<string | null>(null);

  const svgRef = useRef<SVGSVGElement>(null);
  const drag = useRef<{
    startX: number;
    startY: number;
    center: Vec2;
  } | null>(null);
  /** Whether the last mouse press turned into a drag, so it isn't treated as a click. */
  const wasDragged = useRef(false);

  // World half-size of the visible area, in LY.
  const half = extent / zoom;
  const viewPx = svgRef.current
    ? Math.min(svgRef.current.clientWidth, svgRef.current.clientHeight) || 500
    : 500;
  // LY per screen pixel, used to keep text and strokes the same size at any zoom.
  const u = (2 * half) / viewPx;

  const starfield = useMemo(() => makeStarfield(extent, 500), [extent]);
  const gridPaths = useMemo(
    () => makeGrid(extent, grid.spacing, grid.major_every),
    [extent, grid.spacing, grid.major_every],
  );
  const regionPaths = useMemo(
    () =>
      regions.map((region) => ({
        region,
        path: polygonPath(region.points),
        label: region.label_at || centroid(region.points),
      })),
    [regions],
  );
  const laneLines = useMemo(() => {
    const posById: Record<string, Vec2> = {};
    for (const poi of pois) {
      posById[poi.id] = poi.pos;
    }
    return lanes.flatMap((lane, index) => {
      const from = posById[lane.from];
      const to = typeof lane.to === 'string' ? posById[lane.to] : lane.to;
      if (!from || !to) {
        return [];
      }
      const type = lane.type && LANE_STYLES[lane.type] ? lane.type : 'warp';
      return [{ key: index, from, to, type }];
    });
  }, [lanes, pois]);
  const regionsById = useMemo(() => {
    const result: Record<string, StarmapRegion> = {};
    for (const region of regions) {
      result[region.id] = region;
    }
    return result;
  }, [regions]);

  const sortedPois: PoiWithDistance[] = useMemo(
    () =>
      pois
        .map((poi) => ({ ...poi, distance: distance(position, poi.pos) }))
        .sort((a, b) => a.distance - b.distance),
    [pois, position[0], position[1]],
  );
  const nearest = sortedPois.slice(0, NEAREST_LINES);
  const selected = sortedPois.find((poi) => poi.id === selectedId);
  const currentRegions = regions.filter((region) =>
    pointInPolygon(position, region.points),
  );

  /** Converts a mouse event position to world coordinates. */
  const screenToWorld = (clientX: number, clientY: number): Vec2 | null => {
    const svg = svgRef.current;
    if (!svg) {
      return null;
    }
    const rect = svg.getBoundingClientRect();
    const scale = Math.min(rect.width, rect.height) / (2 * half);
    return [
      center[0] + (clientX - rect.left - rect.width / 2) / scale,
      center[1] - (clientY - rect.top - rect.height / 2) / scale,
    ];
  };

  const zoomAt = (factor: number, anchor?: Vec2 | null) => {
    const newZoom = Math.min(MAX_ZOOM, Math.max(MIN_ZOOM, zoom * factor));
    if (anchor) {
      // Keep the point under the cursor in place.
      const ratio = zoom / newZoom;
      setCenter([
        anchor[0] - (anchor[0] - center[0]) * ratio,
        anchor[1] - (anchor[1] - center[1]) * ratio,
      ]);
    }
    setZoom(newZoom);
  };

  // Wheel zoom; registered natively so it can be non-passive and not scroll the window.
  useEffect(() => {
    const svg = svgRef.current;
    if (!svg) {
      return;
    }
    const onWheel = (e: WheelEvent) => {
      e.preventDefault();
      zoomAt(
        e.deltaY < 0 ? ZOOM_STEP : 1 / ZOOM_STEP,
        screenToWorld(e.clientX, e.clientY),
      );
    };
    svg.addEventListener('wheel', onWheel, { passive: false });
    return () => svg.removeEventListener('wheel', onWheel);
  });

  const onMouseDown = (e: React.MouseEvent) => {
    drag.current = {
      startX: e.clientX,
      startY: e.clientY,
      center,
    };
    wasDragged.current = false;
  };

  const onMouseMove = (e: React.MouseEvent) => {
    const d = drag.current;
    const svg = svgRef.current;
    if (!d || !svg) {
      return;
    }
    const dx = e.clientX - d.startX;
    const dy = e.clientY - d.startY;
    if (Math.abs(dx) + Math.abs(dy) > 3) {
      wasDragged.current = true;
    }
    const rect = svg.getBoundingClientRect();
    const scale = Math.min(rect.width, rect.height) / (2 * half);
    setCenter([d.center[0] - dx / scale, d.center[1] + dy / scale]);
  };

  const endDrag = () => {
    drag.current = null;
  };

  const selectPoi = (id: string, focus: boolean) => {
    setSelectedId(id === selectedId && !focus ? null : id);
    if (focus) {
      const poi = pois.find((p) => p.id === id);
      if (poi) {
        setCenter(poi.pos);
        setZoom(Math.max(zoom, 3));
      }
    }
  };

  const fontSize = 11 * u;
  const viewBox = `${center[0] - half} ${-center[1] - half} ${2 * half} ${2 * half}`;

  return (
    <>
      <Section
        title="Galactic Starmap"
        buttons={
          <>
            <Button icon="plus" onClick={() => zoomAt(ZOOM_STEP)} />
            <Button icon="minus" onClick={() => zoomAt(1 / ZOOM_STEP)} />
            <Button icon="crosshairs" onClick={() => setCenter(position)}>
              Center
            </Button>
            <Button
              icon="globe"
              onClick={() => {
                setCenter([0, 0]);
                setZoom(1);
              }}
            >
              Reset
            </Button>
          </>
        }
      >
        <Stack mb={1}>
          <Stack.Item grow>
            Position: <b>{formatCoords(position)} LY</b>
          </Stack.Item>
          <Stack.Item grow>
            Territory:{' '}
            <b>
              {currentRegions.length
                ? currentRegions.map((r) => r.name).join(', ')
                : 'Unclaimed space'}
            </b>
          </Stack.Item>
          <Stack.Item color="label">Zoom: {zoom.toFixed(1)}x</Stack.Item>
        </Stack>
        <Box
          style={{
            background: '#05060d',
            border: '1px solid rgba(110, 150, 230, 0.4)',
            cursor: 'grab',
          }}
        >
          <svg
            ref={svgRef}
            width="100%"
            height={height}
            viewBox={viewBox}
            preserveAspectRatio="xMidYMid meet"
            style={{ display: 'block', userSelect: 'none' }}
            onMouseDown={onMouseDown}
            onMouseMove={onMouseMove}
            onMouseUp={endDrag}
            onMouseLeave={endDrag}
          >
            <defs>
              <clipPath id="starmap-clip">
                <circle cx={0} cy={0} r={extent} />
              </clipPath>
              {regions
                .filter((region) => region.hatch)
                .map((region) => (
                  <pattern
                    key={region.id}
                    id={`starmap-hatch-${region.id}`}
                    patternUnits="userSpaceOnUse"
                    width={6 * u}
                    height={6 * u}
                    patternTransform="rotate(45)"
                  >
                    <line
                      x1={0}
                      y1={0}
                      x2={0}
                      y2={6 * u}
                      stroke={region.color}
                      strokeWidth={4 * u}
                      strokeOpacity={0.45}
                    />
                  </pattern>
                ))}
            </defs>

            {/* Background */}
            {starfield.map((star, i) => (
              <circle
                key={i}
                cx={star.x}
                cy={star.y}
                r={star.r}
                fill="#fff"
                opacity={star.o}
              />
            ))}
            {background && (
              <MapImage
                image={background}
                opacity={background.opacity ?? 1}
              />
            )}

            {/* Grid */}
            <g clipPath="url(#starmap-clip)" fill="none">
              <path
                d={gridPaths.minor}
                stroke={COLOR_GRID_MINOR}
                strokeWidth={0.6 * u}
              />
              <path
                d={gridPaths.major}
                stroke={COLOR_GRID_MAJOR}
                strokeWidth={1 * u}
              />
            </g>
            {vignette && <Vignette vignette={vignette} extent={extent} />}
            <g fill="none" stroke={COLOR_RING} strokeWidth={1 * u}>
              <line x1={-extent} y1={0} x2={extent} y2={0} />
              <line x1={0} y1={-extent} x2={0} y2={extent} />
              <circle cx={0} cy={0} r={extent} />
              {grid.rings.map((ring) => (
                <circle key={ring} cx={0} cy={0} r={ring} />
              ))}
            </g>
            <g fill={COLOR_RING} fontSize={9 * u}>
              {grid.rings.map((ring) => (
                <text key={ring} x={ring + 2 * u} y={-3 * u}>
                  {ring} LY
                </text>
              ))}
            </g>
            <text
              x={0}
              y={-extent - 6 * u}
              fill="#fff"
              fontSize={14 * u}
              textAnchor="middle"
            >
              ▲ GALACTIC NORTH
            </text>

            {/* Regions */}
            {regionPaths.map(({ region, path }) => (
              <path
                key={region.id}
                d={path}
                fill={
                  region.hatch
                    ? `url(#starmap-hatch-${region.id})`
                    : region.color
                }
                fillOpacity={region.hatch ? 1 : 0.12}
                stroke={region.color}
                strokeOpacity={0.8}
                strokeWidth={1.5 * u}
              />
            ))}
            {regions.map(
              (region) =>
                region.emblem && (
                  <MapImage
                    key={region.id}
                    image={region.emblem}
                    opacity={region.emblem.opacity ?? EMBLEM_OPACITY}
                  />
                ),
            )}
            {regionPaths.map(({ region, label }) => (
              <text
                key={region.id}
                x={label[0]}
                y={-label[1]}
                fill={region.color}
                fontSize={12 * u}
                fontWeight="bold"
                letterSpacing={1.5 * u}
                textAnchor="middle"
                opacity={0.9}
                style={{ pointerEvents: 'none' }}
              >
                {region.name.toUpperCase()}
              </text>
            ))}

            {/* Travel lanes */}
            <g
              fill="none"
              strokeWidth={1 * u}
              style={{ pointerEvents: 'none' }}
            >
              {laneLines.map(({ key, from, to, type }) => {
                const style = LANE_STYLES[type];
                return (
                  <g key={key} stroke={style.color}>
                    <line
                      x1={from[0]}
                      y1={-from[1]}
                      x2={to[0]}
                      y2={-to[1]}
                      strokeOpacity={style.opacity}
                      strokeDasharray={style.dash?.map((d) => d * u).join(' ')}
                    />
                    {type === 'frontier' && (
                      <path
                        d={arrowPath(from, to, 7 * u)}
                        strokeOpacity={style.opacity * 2}
                      />
                    )}
                  </g>
                );
              })}
            </g>

            {/* Distance lines to the nearest POIs, and the selected one */}
            <g strokeWidth={1 * u} strokeDasharray={`${4 * u} ${3 * u}`}>
              {[
                ...nearest,
                ...(selected && !nearest.includes(selected) ? [selected] : []),
              ].map((poi) => {
                const isSelected = poi.id === selectedId;
                const color = isSelected ? COLOR_SELECTED : COLOR_POSITION;
                const mid: Vec2 = [
                  (poi.pos[0] + position[0]) / 2,
                  (poi.pos[1] + position[1]) / 2,
                ];
                return (
                  <g key={poi.id}>
                    <line
                      x1={position[0]}
                      y1={-position[1]}
                      x2={poi.pos[0]}
                      y2={-poi.pos[1]}
                      stroke={color}
                      opacity={0.8}
                    />
                    <text
                      x={mid[0]}
                      y={-mid[1] - 3 * u}
                      fill={color}
                      fontSize={9 * u}
                      textAnchor="middle"
                      stroke="none"
                    >
                      {poi.distance.toFixed(1)} LY
                    </text>
                  </g>
                );
              })}
            </g>

            {/* POIs */}
            {sortedPois.map((poi) => {
              const [x, y] = [poi.pos[0], -poi.pos[1]];
              const isArea = poi.type === 'area';
              const isSelected = poi.id === selectedId;
              const regionColor = poi.region
                ? regionsById[poi.region]?.color
                : undefined;
              return (
                <g
                  key={poi.id}
                  style={{ cursor: 'pointer' }}
                  onClick={() => {
                    if (!wasDragged.current) {
                      selectPoi(poi.id, false);
                    }
                  }}
                >
                  <title>
                    {`${poi.name} (${poi.type})\n${formatCoords(poi.pos)} LY\n${poi.distance.toFixed(1)} LY away`}
                  </title>
                  {isSelected && (
                    <circle
                      cx={x}
                      cy={y}
                      r={9 * u}
                      fill="none"
                      stroke={COLOR_SELECTED}
                      strokeWidth={1.5 * u}
                    />
                  )}
                  {poi.type === 'planet' && (
                    <>
                      <circle
                        cx={x}
                        cy={y}
                        r={7 * u}
                        fill={regionColor || '#9fb8ff'}
                        opacity={0.3}
                      />
                      {poi.capital ? (
                        <polygon
                          points={starPoints(x, y, 6.5 * u, 2.8 * u)}
                          fill="#fff4d6"
                          stroke="#000"
                          strokeWidth={0.6 * u}
                        />
                      ) : (
                        <circle
                          cx={x}
                          cy={y}
                          r={3.5 * u}
                          fill="#e8f4ff"
                          stroke="#000"
                          strokeWidth={0.5 * u}
                        />
                      )}
                    </>
                  )}
                  {poi.type === 'star' && (
                    <circle cx={x} cy={y} r={4.5 * u} fill="#ffe070" />
                  )}
                  {poi.type === 'station' && (
                    <rect
                      x={x - 3 * u}
                      y={y - 3 * u}
                      width={6 * u}
                      height={6 * u}
                      fill="#40e0ff"
                    />
                  )}
                  {isArea && (
                    <circle cx={x} cy={y} r={2.5 * u} fill={COLOR_AREA} />
                  )}
                  <text
                    x={x}
                    y={y - (isArea ? 5 : 8) * u}
                    fill={isArea ? COLOR_AREA : COLOR_LABEL}
                    fontSize={(isArea ? 0.8 : 1) * fontSize}
                    fontStyle={isArea ? 'italic' : undefined}
                    textAnchor="middle"
                    stroke="#000"
                    strokeWidth={2.5 * u}
                    paintOrder="stroke"
                  >
                    {poi.name}
                  </text>
                </g>
              );
            })}

            {/* Current position */}
            <g
              stroke={COLOR_POSITION}
              strokeWidth={1.5 * u}
              fill="none"
              style={{ pointerEvents: 'none' }}
            >
              <circle cx={position[0]} cy={-position[1]} r={6 * u} />
              <line
                x1={position[0] - 11 * u}
                y1={-position[1]}
                x2={position[0] - 3 * u}
                y2={-position[1]}
              />
              <line
                x1={position[0] + 3 * u}
                y1={-position[1]}
                x2={position[0] + 11 * u}
                y2={-position[1]}
              />
              <line
                x1={position[0]}
                y1={-position[1] - 11 * u}
                x2={position[0]}
                y2={-position[1] - 3 * u}
              />
              <line
                x1={position[0]}
                y1={-position[1] + 3 * u}
                x2={position[0]}
                y2={-position[1] + 11 * u}
              />
              <text
                x={position[0]}
                y={-position[1] + 22 * u}
                fill={COLOR_POSITION}
                stroke="#000"
                strokeWidth={2.5 * u}
                paintOrder="stroke"
                fontSize={10 * u}
                fontWeight="bold"
                textAnchor="middle"
              >
                CURRENT POSITION
              </text>
            </g>
          </svg>
        </Box>
        <Box color="label" mt={0.5} fontSize={0.9}>
          Drag to pan, scroll to zoom. Click a location to select it.
        </Box>
      </Section>

      {selected && (
        <Section
          title={selected.name}
          buttons={
            <>
              <Button
                icon="search"
                onClick={() => selectPoi(selected.id, true)}
              >
                Focus
              </Button>
              <Button icon="times" onClick={() => setSelectedId(null)} />
            </>
          }
        >
          <Table>
            <Table.Row>
              <Table.Cell color="label">Type:</Table.Cell>
              <Table.Cell>{selected.type}</Table.Cell>
              <Table.Cell color="label">Territory:</Table.Cell>
              <Table.Cell>
                {(selected.region && regionsById[selected.region]?.name) ||
                  'Unclaimed'}
              </Table.Cell>
            </Table.Row>
            <Table.Row>
              <Table.Cell color="label">Coordinates:</Table.Cell>
              <Table.Cell>{formatCoords(selected.pos)} LY</Table.Cell>
              <Table.Cell color="label">Distance:</Table.Cell>
              <Table.Cell>{selected.distance.toFixed(1)} LY</Table.Cell>
            </Table.Row>
            {selected.planet && (
              <Table.Row>
                <Table.Cell color="label">Capital world:</Table.Cell>
                <Table.Cell>{selected.planet}</Table.Cell>
              </Table.Row>
            )}
          </Table>
          {selected.desc && <Box mt={1}>{selected.desc}</Box>}
        </Section>
      )}

      <Section title="Known Locations">
        <Table>
          <Table.Row header>
            <Table.Cell>Name</Table.Cell>
            <Table.Cell>Type</Table.Cell>
            <Table.Cell>Territory</Table.Cell>
            <Table.Cell textAlign="right">Coordinates</Table.Cell>
            <Table.Cell textAlign="right">Distance</Table.Cell>
          </Table.Row>
          {sortedPois.map((poi) => (
            <Table.Row key={poi.id} className="candystripe">
              <Table.Cell>
                <Button
                  fluid
                  selected={poi.id === selectedId}
                  color="transparent"
                  onClick={() => selectPoi(poi.id, true)}
                >
                  {poi.name}
                </Button>
              </Table.Cell>
              <Table.Cell color={poi.type === 'area' ? 'good' : undefined}>
                {poi.type}
              </Table.Cell>
              <Table.Cell
                color={poi.region ? regionsById[poi.region]?.color : 'label'}
              >
                {(poi.region && regionsById[poi.region]?.name) || 'Unclaimed'}
              </Table.Cell>
              <Table.Cell textAlign="right">{formatCoords(poi.pos)}</Table.Cell>
              <Table.Cell textAlign="right">
                {poi.distance.toFixed(1)} LY
              </Table.Cell>
            </Table.Row>
          ))}
        </Table>
      </Section>
    </>
  );
};
