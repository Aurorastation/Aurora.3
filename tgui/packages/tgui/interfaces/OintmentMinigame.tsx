import { useEffect, useRef, useState } from 'react';
import {
  Box,
  Button,
  Flex,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type OintmentWoundData = {
  id: string;
  desc: string;
  damageType?: string;
  damage: number;
  salved: boolean;
  isBandaged: boolean;
  x: number;
  y: number;
  angle?: number;
};

type OintmentMinigameData = {
  patientName: string;
  limbName: string;
  nextLimbName?: string | null;
  chargesLeft: number;
  spraysInCharge: number;
  isAdvanced: boolean;
  skinColor: string;
  bloodColor: string;
  limbBurnDamage?: number;
  medicineSkill: number;
  userPain: number;
  allSalved: boolean;
  wounds: OintmentWoundData[];
};

function parseHex(hex: string): [number, number, number] {
  const clean = (hex || '').replace('#', '').trim();
  if (clean.length === 3) {
    return [
      parseInt(clean[0] + clean[0], 16) || 0,
      parseInt(clean[1] + clean[1], 16) || 0,
      parseInt(clean[2] + clean[2], 16) || 0,
    ];
  }
  if (clean.length >= 6) {
    return [
      parseInt(clean.slice(0, 2), 16) || 0,
      parseInt(clean.slice(2, 4), 16) || 0,
      parseInt(clean.slice(4, 6), 16) || 0,
    ];
  }
  return [212, 159, 133];
}

function adjustHex(hex: string, factor: number, add = 0): string {
  const [r, g, b] = parseHex(hex);
  const clamp = (n: number) => Math.max(0, Math.min(255, Math.round(n)));
  return `rgb(${clamp(r * factor + add)}, ${clamp(g * factor + add)}, ${clamp(b * factor + add)})`;
}

function getLimbPath(limbName: string): string {
  const name = (limbName || '').toLowerCase();
  if (name.includes('head')) {
    return 'M 120,16 C 160,16 182,46 182,95 C 182,142 158,174 140,188 L 140,214 L 100,214 L 100,188 C 82,174 58,142 58,95 C 58,46 80,16 120,16 Z';
  }
  if (
    name.includes('chest') ||
    name.includes('torso') ||
    name.includes('upper body')
  ) {
    return 'M 98,12 Q 120,24 142,12 L 188,24 C 204,32 208,60 202,95 L 186,162 L 178,210 L 62,210 L 54,162 L 38,95 C 32,60 36,32 52,24 Z';
  }
  if (name.includes('groin') || name.includes('lower body')) {
    return 'M 66,14 L 174,14 C 186,52 198,92 194,136 C 188,176 168,204 144,210 L 126,210 L 120,192 L 114,210 L 96,210 C 72,204 52,176 46,136 C 42,92 54,52 66,14 Z';
  }
  if (name.includes('hand')) {
    if (name.includes('left')) {
      return 'M 90,210 L 88,162 C 76,142 66,118 56,104 C 48,94 58,82 68,92 L 82,110 L 82,44 C 82,20 106,14 124,14 C 146,14 162,24 162,48 L 162,132 C 162,152 154,162 150,168 L 150,210 Z';
    }
    return 'M 90,210 L 90,168 C 86,162 78,152 78,132 L 78,48 C 78,24 94,14 116,14 C 134,14 158,20 158,44 L 158,110 L 172,92 C 182,82 192,94 184,104 C 174,118 164,142 152,162 L 150,210 Z';
  }
  if (name.includes('foot')) {
    if (name.includes('left')) {
      return 'M 88,12 L 146,12 L 150,96 C 156,132 176,162 176,188 C 176,204 156,212 120,212 C 88,212 74,202 74,182 C 74,154 84,124 86,92 Z';
    }
    return 'M 94,12 L 152,12 L 154,92 C 156,124 166,154 166,182 C 166,202 152,212 120,212 C 84,212 64,204 64,188 C 64,162 84,132 90,96 Z';
  }
  if (name.includes('leg')) {
    return 'M 74,8 L 166,8 C 174,55 172,105 162,145 C 156,175 158,196 160,212 L 80,212 C 82,196 84,175 78,145 C 68,105 66,55 74,8 Z';
  }
  return 'M 80,8 L 160,8 C 166,55 164,105 154,150 C 150,174 152,196 152,212 L 88,212 C 88,196 90,174 86,150 C 76,105 74,55 80,8 Z';
}

export const OintmentMinigame = () => {
  const { act, data } = useBackend<OintmentMinigameData>();
  const {
    patientName,
    limbName,
    nextLimbName,
    chargesLeft = 0,
    spraysInCharge = 0,
    isAdvanced,
    skinColor = '#d49f85',
    bloodColor = '#a10808',
    limbBurnDamage = 0,
    medicineSkill = 0,
    userPain = 0,
    allSalved,
    wounds = [],
  } = data;

  const canvasRef = useRef<HTMLDivElement>(null);
  const mousePosRef = useRef<{ x: number; y: number } | null>(null);
  const cursorPosRef = useRef<{ x: number; y: number }>({ x: 50, y: 50 });
  const sprayingRef = useRef(false);
  const doseRef = useRef(0);
  const targetWoundIdRef = useRef<string | null>(null);

  const [hovering, setHovering] = useState(false);
  const [spraying, setSpraying] = useState(false);
  const [mousePos, setMousePos] = useState<{ x: number; y: number } | null>(
    null,
  );
  const [cursorPos, setCursorPos] = useState<{ x: number; y: number }>({
    x: 50,
    y: 50,
  });
  const [dose, setDose] = useState(0);
  const [feedback, setFeedback] = useState<string>(
    'Aim the nozzle over an unbandaged burn and hold to spray until the needle hits the green zone.',
  );
  const [feedbackColor, setFeedbackColor] = useState<string>('grey');

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        act('finish');
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  useEffect(() => {
    sprayingRef.current = false;
    setSpraying(false);
    doseRef.current = 0;
    setDose(0);
    setFeedback(
      'Aim the nozzle over an unbandaged burn and hold to spray until the needle hits the green zone.',
    );
    setFeedbackColor('grey');
  }, [limbName]);

  const sweetMin = Math.max(46, 60 - medicineSkill * 3);
  const sweetMax = Math.min(90, 80 + medicineSkill * 2);

  const getRelPos = (e: React.PointerEvent<HTMLDivElement>) => {
    const rect = canvasRef.current?.getBoundingClientRect();
    if (!rect) return { x: 50, y: 50 };
    const x = Math.max(
      0,
      Math.min(100, ((e.clientX - rect.left) / rect.width) * 100),
    );
    const y = Math.max(
      0,
      Math.min(100, ((e.clientY - rect.top) / rect.height) * 100),
    );
    return { x, y };
  };

  const finishSpray = (finalDose: number) => {
    if (!sprayingRef.current) return;
    sprayingRef.current = false;
    setSpraying(false);

    const cur = cursorPosRef.current;
    const closest = wounds
      .map((w) => ({
        wound: w,
        dist: Math.hypot(w.x - cur.x, w.y - cur.y),
      }))
      .sort((a, b) => a.dist - b.dist)[0];

    if (!closest || closest.dist > 18) {
      setFeedback('Missed the burn! Aim directly over an unbandaged wound.');
      setFeedbackColor('orange');
      doseRef.current = 0;
      setDose(0);
      return;
    }

    const w = closest.wound;
    if (w.isBandaged) {
      setFeedback(
        'That wound is bandaged! Remove the bandages before applying ointment.',
      );
      setFeedbackColor('red');
      doseRef.current = 0;
      setDose(0);
      return;
    }

    const overshot = finalDose > sweetMax;
    const inSweet = finalDose >= sweetMin && finalDose <= sweetMax;

    let effectiveness = 0.4;
    if (inSweet) {
      effectiveness = 1.0;
      setFeedback('Even coating! Burn soothed cleanly.');
      setFeedbackColor('green');
    } else if (overshot) {
      effectiveness = 0.4;
      setFeedback('Overshot! Excess spray stung the raw burn!');
      setFeedbackColor('red');
    } else {
      effectiveness = Math.max(0.25, (finalDose / sweetMin) * 0.6);
      setFeedback('Too light — hold a bit longer until the green zone.');
      setFeedbackColor('orange');
    }

    act('spray', {
      woundId: w.id,
      effectiveness,
      overshot,
    });

    doseRef.current = 0;
    setDose(0);
  };

  useEffect(() => {
    let rafId = 0;
    let lastTime = performance.now();

    const step = (now: number) => {
      const dt = Math.min(0.05, (now - lastTime) / 1000);
      lastTime = now;

      const target = mousePosRef.current;
      if (target) {
        const cur = cursorPosRef.current;
        const painFactor = Math.min(1, Math.max(0, userPain / 80));
        const maxSpeed = Math.max(
          55,
          95 + medicineSkill * 10 - painFactor * 24,
        );

        const dx = target.x - cur.x;
        const dy = target.y - cur.y;
        const dist = Math.hypot(dx, dy);

        let nx = cur.x;
        let ny = cur.y;
        if (dist > 0.05) {
          const maxStep = maxSpeed * dt;
          const smoothStep = dist * (1 - Math.exp(-7.5 * dt));
          const move = Math.min(dist, maxStep, smoothStep);
          nx += (dx / dist) * move;
          ny += (dy / dist) * move;
        }

        if (userPain > 5) {
          const t = now * 0.0045;
          const jitterAmp = painFactor * 1.15;
          nx +=
            (Math.sin(t * 1.1) * 0.7 + Math.sin(t * 2.1) * 0.3) * jitterAmp;
          ny +=
            (Math.cos(t * 1.3) * 0.7 + Math.cos(t * 2.4) * 0.3) * jitterAmp;
        }

        nx = Math.max(2, Math.min(98, nx));
        ny = Math.max(2, Math.min(98, ny));
        cursorPosRef.current = { x: nx, y: ny };
        setCursorPos({ x: nx, y: ny });

        if (sprayingRef.current) {
          const closest = wounds
            .map((w) => ({
              wound: w,
              dist: Math.hypot(w.x - nx, w.y - ny),
            }))
            .sort((a, b) => a.dist - b.dist)[0];

          const onTarget = closest && closest.dist <= 16;
          targetWoundIdRef.current = onTarget ? closest.wound.id : null;
          const fillRate = onTarget ? 42 : 18;
          const nextDose = Math.min(100, doseRef.current + fillRate * dt);
          doseRef.current = nextDose;
          setDose(nextDose);

          if (nextDose >= 99) {
            finishSpray(100);
          }
        }
      }

      rafId = requestAnimationFrame(step);
    };

    rafId = requestAnimationFrame(step);
    return () => cancelAnimationFrame(rafId);
  }, [userPain, medicineSkill, sweetMin, sweetMax, wounds]);

  const handlePointerEnter = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    setHovering(true);
    mousePosRef.current = pos;
    setMousePos(pos);
    if (!sprayingRef.current) {
      cursorPosRef.current = pos;
      setCursorPos(pos);
    }
  };

  const handlePointerLeave = () => {
    setHovering(false);
    if (!sprayingRef.current) {
      mousePosRef.current = null;
      setMousePos(null);
    }
  };

  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (allSalved || chargesLeft <= 0) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
    sprayingRef.current = true;
    setSpraying(true);
    doseRef.current = 4;
    setDose(4);
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
  };

  const handlePointerUp = () => {
    if (sprayingRef.current) {
      finishSpray(doseRef.current);
    }
  };

  const isCensored = true;
  const displaySkin = isCensored ? '#556578' : skinColor;
  const skinHighlight = adjustHex(displaySkin, 1.08, 12);
  const skinShadow = adjustHex(displaySkin, 0.72, 0);
  const skinStroke = adjustHex(displaySkin, 0.5, 0);
  const bloodDark = adjustHex(bloodColor, 0.48, 0);
  const limbPath = getLimbPath(limbName);

  const inSweetSpot = dose >= sweetMin && dose <= sweetMax;
  const overshot = dose > sweetMax;
  const doseColor = inSweetSpot
    ? '#48c774'
    : overshot
      ? '#f14668'
      : '#38bdf8';

  return (
    <Window
      width={540}
      height={575}
      title={`Treating Burns on ${patientName}'s ${limbName}`}
    >
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Section>
              <Flex justify="space-between" align="center">
                <Box>
                  <b>Limb:</b> {limbName}
                </Box>
                <Box>
                  <b>{isAdvanced ? 'Burn Kit' : 'Ointment'}:</b> {chargesLeft}{' '}
                  left ({spraysInCharge}/2 sprays)
                </Box>
              </Flex>
            </Section>
          </Stack.Item>

          <Stack.Item grow>
            <Section
              title="Apply Ointment Spray"
              fill
              buttons={
                <>
                  {Boolean(nextLimbName) && (
                    <Button
                      icon="arrow-right"
                      color={allSalved ? 'good' : 'default'}
                      disabled={chargesLeft <= 0}
                      onClick={() => act('next_limb')}
                    >
                      Next: {nextLimbName}
                    </Button>
                  )}
                  <Button
                    icon="check"
                    color={allSalved && !nextLimbName ? 'good' : 'default'}
                    onClick={() => act('finish')}
                  >
                    {allSalved ? 'Done' : 'Stop Early'}
                  </Button>
                </>
              }
            >
              <Stack vertical fill>
                <Stack.Item>
                  {userPain > 10 && (
                    <NoticeBox color="red">
                      Your hands are shaking from pain!
                    </NoticeBox>
                  )}
                  <NoticeBox color={feedbackColor}>{feedback}</NoticeBox>
                </Stack.Item>

                <Stack.Item grow>
                  <div
                    ref={canvasRef}
                    onPointerEnter={handlePointerEnter}
                    onPointerLeave={handlePointerLeave}
                    onPointerDown={handlePointerDown}
                    onPointerMove={handlePointerMove}
                    onPointerUp={handlePointerUp}
                    onPointerCancel={handlePointerUp}
                    style={{
                      position: 'relative',
                      width: '100%',
                      height: '230px',
                      background:
                        'radial-gradient(circle at 50% 45%, #1d2530 0%, #0f1318 100%)',
                      border: '1px solid #354150',
                      borderRadius: '6px',
                      overflow: 'hidden',
                      cursor: allSalved ? 'default' : 'none',
                      userSelect: 'none',
                      touchAction: 'none',
                    }}
                  >
                    <svg
                      viewBox="0 0 240 220"
                      preserveAspectRatio="xMidYMid meet"
                      style={{
                        position: 'absolute',
                        inset: 0,
                        width: '100%',
                        height: '100%',
                        pointerEvents: 'none',
                      }}
                    >
                      <defs>
                        <pattern
                          id="medGridOintment"
                          width="16"
                          height="16"
                          patternUnits="userSpaceOnUse"
                        >
                          <path
                            d="M 16 0 L 0 0 0 16"
                            fill="none"
                            stroke="rgba(120, 170, 220, 0.06)"
                            strokeWidth="1"
                          />
                        </pattern>
                        <linearGradient
                          id="limbGradOintment"
                          x1="0%"
                          y1="0%"
                          x2="100%"
                          y2="0%"
                        >
                          <stop offset="0%" stopColor={skinShadow} />
                          <stop offset="28%" stopColor={displaySkin} />
                          <stop offset="52%" stopColor={skinHighlight} />
                          <stop offset="78%" stopColor={displaySkin} />
                          <stop offset="100%" stopColor={skinShadow} />
                        </linearGradient>
                        <clipPath id="limbClipOintment">
                          <path d={limbPath} />
                        </clipPath>
                      </defs>

                      <rect
                        width="240"
                        height="220"
                        fill="url(#medGridOintment)"
                      />
                      <path
                        d={limbPath}
                        transform="translate(3, 4)"
                        fill="rgba(0,0,0,0.45)"
                      />
                      <path
                        d={limbPath}
                        fill="url(#limbGradOintment)"
                        stroke={skinStroke}
                        strokeWidth="1.8"
                      />

                      <g clipPath="url(#limbClipOintment)">
                        {!isCensored && limbBurnDamage > 0 && (
                          <g
                            opacity={Math.min(0.42, 0.08 + limbBurnDamage / 120)}
                          >
                            <ellipse
                              cx="120"
                              cy="110"
                              rx="58"
                              ry="85"
                              fill="#1a1210"
                            />
                            <ellipse
                              cx="108"
                              cy="95"
                              rx="34"
                              ry="54"
                              fill="#3b1c14"
                            />
                          </g>
                        )}

                        {wounds.map((w) => {
                          const wx = (w.x / 100) * 240;
                          const wy = (w.y / 100) * 220;
                          const wSize = Math.min(28, 10 + w.damage * 0.25);
                          const angle = w.angle || 0;
                          const dType = (w.damageType || '').toLowerCase();
                          const isBurn =
                            dType === 'burn' ||
                            dType === 'laser' ||
                            (w.desc || '').toLowerCase().includes('burn');

                          return (
                            <g key={w.id}>
                              {isCensored ? (
                                <g transform={`translate(${wx}, ${wy})`}>
                                  <circle
                                    r={Math.max(10, wSize * 0.72)}
                                    fill={
                                      w.salved
                                        ? 'rgba(56, 189, 248, 0.25)'
                                        : 'rgba(245, 158, 11, 0.28)'
                                    }
                                    stroke={w.salved ? '#38bdf8' : '#f59e0b'}
                                    strokeWidth="1.6"
                                    strokeDasharray={w.salved ? 'none' : '4 2'}
                                  />
                                  <circle
                                    r="3"
                                    fill={w.salved ? '#38bdf8' : '#fbbf24'}
                                  />
                                </g>
                              ) : (
                                <g
                                  transform={`translate(${wx}, ${wy}) rotate(${angle})`}
                                >
                                  {isBurn ? (
                                    <g>
                                      <ellipse
                                        rx={wSize * 1.15}
                                        ry={wSize * 0.72}
                                        fill="#8b261d"
                                        opacity="0.65"
                                      />
                                      <ellipse
                                        rx={wSize * 0.88}
                                        ry={wSize * 0.52}
                                        fill="#241614"
                                      />
                                      <ellipse
                                        rx={wSize * 0.62}
                                        ry={wSize * 0.34}
                                        fill="#0d0a0a"
                                      />
                                      <path
                                        d={`M ${-wSize * 0.55},0 L ${-wSize * 0.15},${-wSize * 0.14} L ${wSize * 0.2},${wSize * 0.12} L ${wSize * 0.52},${-wSize * 0.06}`}
                                        fill="none"
                                        stroke="#c24127"
                                        strokeWidth="1.1"
                                        opacity="0.85"
                                      />
                                    </g>
                                  ) : (
                                    <ellipse
                                      rx={wSize}
                                      ry={wSize * 0.45}
                                      fill={bloodDark}
                                      opacity="0.7"
                                    />
                                  )}
                                  {w.salved && (
                                    <ellipse
                                      rx={wSize * 1.1}
                                      ry={wSize * 0.68}
                                      fill={isAdvanced ? '#38bdf8' : '#7dd3fc'}
                                      opacity="0.38"
                                      stroke="#bae6fd"
                                      strokeWidth="0.9"
                                    />
                                  )}
                                </g>
                              )}
                              {w.isBandaged && (
                                <g
                                  transform={`translate(120, ${wy}) rotate(${angle * 0.3})`}
                                >
                                  <rect
                                    x="-105"
                                    y="-9"
                                    width="210"
                                    height="18"
                                    fill="#ebe7dc"
                                    stroke="rgba(0,0,0,0.3)"
                                    strokeWidth="0.9"
                                  />
                                </g>
                              )}
                            </g>
                          );
                        })}
                      </g>

                      {/* Spray mist cone when holding */}
                      {spraying && (
                        <g
                          transform={`translate(${(cursorPos.x / 100) * 240}, ${(cursorPos.y / 100) * 220})`}
                        >
                          <circle
                            r={10 + (dose / 100) * 14}
                            fill={isAdvanced ? '#38bdf8' : '#7dd3fc'}
                            opacity="0.32"
                          />
                          <circle
                            r={5 + (dose / 100) * 8}
                            fill={isAdvanced ? '#bae6fd' : '#e0f2fe'}
                            opacity="0.45"
                          />
                        </g>
                      )}

                      {/* Mouse Target Crosshair */}
                      {!allSalved && (hovering || spraying) && mousePos && (
                        <circle
                          cx={(mousePos.x / 100) * 240}
                          cy={(mousePos.y / 100) * 220}
                          r="4"
                          fill="none"
                          stroke="#ffffff"
                          strokeWidth="1"
                          opacity="0.45"
                        />
                      )}

                      {/* Ointment Spray Nozzle Cursor */}
                      {!allSalved && (hovering || spraying) && (
                        <g
                          transform={`translate(${(cursorPos.x / 100) * 240}, ${(cursorPos.y / 100) * 220}) rotate(-30)`}
                        >
                          <rect
                            x="-5"
                            y="-12"
                            width="10"
                            height="18"
                            rx="2.5"
                            fill={isAdvanced ? '#0284c7' : '#e2e8f0'}
                            stroke={spraying ? doseColor : '#64748b'}
                            strokeWidth="1.5"
                          />
                          <polygon
                            points="-3,6 3,6 1.5,11 -1.5,11"
                            fill="#94a3b8"
                            stroke="#475569"
                            strokeWidth="0.8"
                          />
                          <circle
                            cx="0"
                            cy="-4"
                            r="2.2"
                            fill={spraying ? doseColor : '#38bdf8'}
                          />
                        </g>
                      )}
                    </svg>
                  </div>
                </Stack.Item>

                <Stack.Item>
                  <Flex justify="space-between" mb={0.5}>
                    <Box>
                      <b>Spray Dose</b>
                    </Box>
                    <Box bold style={{ color: doseColor }}>
                      {!spraying
                        ? 'Ready'
                        : inSweetSpot
                          ? 'Release!'
                          : overshot
                            ? 'Overshot!'
                            : 'Spraying...'}
                    </Box>
                  </Flex>
                  <div
                    style={{
                      position: 'relative',
                      height: '18px',
                      background: '#161b22',
                      border: '1px solid #3c4654',
                      borderRadius: '4px',
                      overflow: 'hidden',
                    }}
                  >
                    <div
                      style={{
                        position: 'absolute',
                        left: `${sweetMin}%`,
                        width: `${sweetMax - sweetMin}%`,
                        top: 0,
                        bottom: 0,
                        background: 'rgba(72, 199, 116, 0.22)',
                        borderLeft: '2px solid #48c774',
                        borderRight: '2px solid #48c774',
                        pointerEvents: 'none',
                      }}
                    />
                    <div
                      style={{
                        width: `${Math.min(100, Math.max(0, dose))}%`,
                        height: '100%',
                        background: doseColor,
                        opacity: 0.45,
                      }}
                    />
                    <div
                      style={{
                        position: 'absolute',
                        left: `${Math.min(99, Math.max(1, dose))}%`,
                        transform: 'translateX(-50%)',
                        top: 0,
                        bottom: 0,
                        width: '4px',
                        background: '#ffffff',
                        boxShadow: `0 0 6px ${doseColor}`,
                        pointerEvents: 'none',
                      }}
                    />
                  </div>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section title="Wounds on Limb">
              <Stack vertical>
                {wounds.map((w) => {
                  const statusLabel = w.salved
                    ? 'Salved'
                    : w.isBandaged
                      ? 'Bandaged'
                      : 'Untreated';
                  const statusColor = w.salved
                    ? 'good'
                    : w.isBandaged
                      ? 'average'
                      : 'bad';
                  return (
                    <Stack.Item key={w.id}>
                      <Flex align="center" justify="space-between" gap={1}>
                        <Box width="70%">{w.desc}</Box>
                        <Box width="30%" textAlign="right" color={statusColor}>
                          {statusLabel}
                        </Box>
                      </Flex>
                    </Stack.Item>
                  );
                })}
              </Stack>
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
