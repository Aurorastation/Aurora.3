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

type CauterizeMinigameData = {
  patientName: string;
  limbName: string;
  arteryName: string;
  toolName?: string;
  isWelder: boolean | number;
  hasArteryCut: boolean | number;
  arteryX: number;
  arteryY: number;
  burnDamage: number;
  medicineSkill: number;
  surgerySkill: number;
  userPain: number;
  heatRate?: number;
  sweetWidth?: number;
  hitRadius?: number;
  cursorPenalty?: number;
  sway?: number;
};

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

export const CauterizeMinigame = () => {
  const { act, data } = useBackend<CauterizeMinigameData>();
  const {
    patientName,
    limbName,
    arteryName = 'artery',
    toolName,
    isWelder,
    hasArteryCut,
    arteryX = 50,
    arteryY = 50,
    burnDamage = 0,
    medicineSkill = 0,
    surgerySkill = 0,
    userPain = 0,
    heatRate = 38,
    sweetWidth = 26,
    hitRadius: rawHitRadius = 16,
    cursorPenalty = 0,
    sway = 0,
  } = data;

  const welderMode = Boolean(isWelder);
  const arteryCut = Boolean(hasArteryCut);

  const canvasRef = useRef<HTMLDivElement>(null);
  const mousePosRef = useRef<{ x: number; y: number } | null>(null);
  const cursorPosRef = useRef<{ x: number; y: number }>({ x: 50, y: 50 });
  const holdingRef = useRef(false);
  const heatRef = useRef(0);

  const [hovering, setHovering] = useState(false);
  const [holding, setHolding] = useState(false);
  const [mousePos, setMousePos] = useState<{ x: number; y: number } | null>(
    null,
  );
  const [cursorPos, setCursorPos] = useState<{ x: number; y: number }>({
    x: 50,
    y: 50,
  });
  const [heat, setHeat] = useState(0);
  const [feedback, setFeedback] = useState<string>(
    'Aim over the severed artery marker and hold until the heat needle hits the green zone, then release.',
  );
  const [feedbackColor, setFeedbackColor] = useState<string>('grey');

  const skillBonus = Math.max(0, medicineSkill - 1) + Math.max(0, surgerySkill - 1);
  const halfSweet = Math.min(24, (sweetWidth + skillBonus * 2.5) / 2);
  const sweetCenter = 60;
  const sweetMin = Math.max(24, sweetCenter - halfSweet);
  const sweetMax = Math.min(88, sweetCenter + halfSweet);
  const hitRadius = rawHitRadius;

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

  const finishCauterize = (finalHeat: number) => {
    if (!holdingRef.current) return;
    holdingRef.current = false;
    setHolding(false);

    const cur = cursorPosRef.current;
    const dist = Math.hypot(cur.x - arteryX, cur.y - arteryY);
    const accuracy =
      dist <= hitRadius
        ? Math.max(0.65, 1.0 - (dist / hitRadius) * 0.35)
        : Math.max(0, 0.5 - (dist - hitRadius) * 0.03);

    const overheated = finalHeat > sweetMax;
    const inSweet = finalHeat >= sweetMin && finalHeat <= sweetMax;
    const tempQuality = inSweet ? 1.0 : overheated ? 0.5 : 0.35;

    if (overheated) {
      setFeedback('Overheated! You scorched the surrounding tissue!');
      setFeedbackColor('red');
    } else if (!inSweet) {
      setFeedback('Not hot enough — hold until the needle reaches the green zone.');
      setFeedbackColor('orange');
    } else if (accuracy < 0.65) {
      setFeedback('Missed the severed artery! Aim directly over the marker.');
      setFeedbackColor('orange');
    } else {
      setFeedback('Artery field-cauterized shut! Permanent scarring formed.');
      setFeedbackColor('green');
    }

    act('cauterize', {
      accuracy,
      tempQuality,
      overheated,
    });

    heatRef.current = 0;
    setHeat(0);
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
          48,
          92 + medicineSkill * 8 - painFactor * 22 - cursorPenalty,
        );

        const dx = target.x - cur.x;
        const dy = target.y - cur.y;
        const dist = Math.hypot(dx, dy);

        let nx = cur.x;
        let ny = cur.y;
        if (dist > 0.05) {
          const maxStep = maxSpeed * dt;
          const smoothStep = dist * (1 - Math.exp(-7.0 * dt));
          const move = Math.min(dist, maxStep, smoothStep);
          nx += (dx / dist) * move;
          ny += (dy / dist) * move;
        }

        if (userPain > 5 || sway > 0) {
          const t = now * 0.0045;
          const jitterAmp = painFactor * 1.15 + sway;
          nx +=
            (Math.sin(t * 1.1) * 0.7 + Math.sin(t * 2.1) * 0.3) * jitterAmp;
          ny +=
            (Math.cos(t * 1.3) * 0.7 + Math.cos(t * 2.4) * 0.3) * jitterAmp;
        }

        nx = Math.max(2, Math.min(98, nx));
        ny = Math.max(2, Math.min(98, ny));
        cursorPosRef.current = { x: nx, y: ny };
        setCursorPos({ x: nx, y: ny });

        if (holdingRef.current) {
          const nextHeat = Math.min(100, heatRef.current + heatRate * dt);
          heatRef.current = nextHeat;
          setHeat(nextHeat);

          if (nextHeat >= 99) {
            finishCauterize(100);
          }
        }
      }

      rafId = requestAnimationFrame(step);
    };

    rafId = requestAnimationFrame(step);
    return () => cancelAnimationFrame(rafId);
  }, [
    userPain,
    medicineSkill,
    heatRate,
    cursorPenalty,
    sway,
    arteryX,
    arteryY,
    sweetMin,
    sweetMax,
  ]);

  const handlePointerEnter = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    setHovering(true);
    mousePosRef.current = pos;
    setMousePos(pos);
    if (!holdingRef.current) {
      cursorPosRef.current = pos;
      setCursorPos(pos);
    }
  };

  const handlePointerLeave = () => {
    setHovering(false);
    if (!holdingRef.current) {
      mousePosRef.current = null;
      setMousePos(null);
    }
  };

  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!arteryCut) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
    holdingRef.current = true;
    setHolding(true);
    heatRef.current = 5;
    setHeat(5);
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
  };

  const handlePointerUp = () => {
    if (holdingRef.current) {
      finishCauterize(heatRef.current);
    }
  };

  const limbPath = getLimbPath(limbName);
  const inSweetSpot = heat >= sweetMin && heat <= sweetMax;
  const overheated = heat > sweetMax;
  const heatColor = inSweetSpot
    ? '#48c774'
    : overheated
      ? '#f14668'
      : '#f59e0b';

  const ax = (arteryX / 100) * 240;
  const ay = (arteryY / 100) * 220;

  return (
    <Window
      width={540}
      height={560}
      title={`Cauterizing ${patientName}'s ${limbName}`}
    >
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Section>
              <Flex justify="space-between" align="center">
                <Box>
                  <b>Limb:</b> {limbName} | <b>Target:</b>{' '}
                  <Box as="span" color={arteryCut ? 'bad' : 'good'} bold>
                    {arteryCut ? `Severed ${arteryName}` : 'Sealed (Scarred)'}
                  </Box>
                </Box>
                <Box>
                  <b>Tool:</b> {toolName || (welderMode ? 'Welding Tool' : 'Cautery')} |{' '}
                  <b>Burn:</b> {burnDamage.toFixed(1)}
                </Box>
              </Flex>
            </Section>
          </Stack.Item>

          <Stack.Item grow>
            <Section
              title="Field Cauterization"
              fill
              buttons={
                <Button
                  icon="check"
                  color={!arteryCut ? 'good' : 'default'}
                  onClick={() => act('finish')}
                >
                  {!arteryCut ? 'Done' : 'Stop'}
                </Button>
              }
            >
              <Stack vertical fill>
                <Stack.Item>
                  {welderMode && arteryCut && (
                    <NoticeBox color="orange">
                      Improvised Welding Tool: High heat speed, narrow sweet
                      spot, and unsteady flame!
                    </NoticeBox>
                  )}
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
                      height: '235px',
                      background:
                        'radial-gradient(circle at 50% 45%, #1d2530 0%, #0f1318 100%)',
                      border: '1px solid #354150',
                      borderRadius: '6px',
                      overflow: 'hidden',
                      cursor: !arteryCut ? 'default' : 'none',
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
                          id="medGridCautery"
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
                          id="limbGradCautery"
                          x1="0%"
                          y1="0%"
                          x2="100%"
                          y2="0%"
                        >
                          <stop offset="0%" stopColor="#3d4957" />
                          <stop offset="28%" stopColor="#556578" />
                          <stop offset="52%" stopColor="#697b91" />
                          <stop offset="78%" stopColor="#556578" />
                          <stop offset="100%" stopColor="#3d4957" />
                        </linearGradient>
                      </defs>

                      <rect
                        width="240"
                        height="220"
                        fill="url(#medGridCautery)"
                      />
                      <path
                        d={limbPath}
                        transform="translate(3, 4)"
                        fill="rgba(0,0,0,0.45)"
                      />
                      <path
                        d={limbPath}
                        fill="url(#limbGradCautery)"
                        stroke="#2b333d"
                        strokeWidth="1.8"
                      />

                      {/* Artery marker */}
                      <g transform={`translate(${ax}, ${ay})`}>
                        <circle
                          r={hitRadius}
                          fill={
                            arteryCut
                              ? 'rgba(239, 68, 68, 0.25)'
                              : 'rgba(72, 199, 116, 0.25)'
                          }
                          stroke={arteryCut ? '#ef4444' : '#48c774'}
                          strokeWidth="1.8"
                          strokeDasharray={arteryCut ? '4 2' : 'none'}
                        />
                        <circle
                          r="4"
                          fill={arteryCut ? '#f87171' : '#48c774'}
                        />
                      </g>

                      {/* Heat glow when holding */}
                      {holding && (
                        <circle
                          cx={(cursorPos.x / 100) * 240}
                          cy={(cursorPos.y / 100) * 220}
                          r={welderMode ? 14 : 10}
                          fill={heatColor}
                          opacity={0.35 + (heat / 100) * 0.25}
                        />
                      )}

                      {/* Mouse target crosshair */}
                      {arteryCut && (hovering || holding) && mousePos && (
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

                      {/* Cautery Pen / Welding Torch Cursor */}
                      {arteryCut && (hovering || holding) && (
                        <g
                          transform={`translate(${(cursorPos.x / 100) * 240}, ${(cursorPos.y / 100) * 220}) rotate(-32)`}
                        >
                          <rect
                            x="-4"
                            y="-16"
                            width="8"
                            height="18"
                            rx="2"
                            fill={welderMode ? '#b91c1c' : '#cbd5e1'}
                            stroke={holding ? heatColor : '#475569'}
                            strokeWidth="1.5"
                          />
                          <polygon
                            points="-2.5,2 2.5,2 0,9"
                            fill={welderMode ? '#f59e0b' : '#94a3b8'}
                          />
                          {welderMode && (
                            <circle
                              cx="0"
                              cy="10"
                              r={holding ? '4.5' : '3'}
                              fill="#38bdf8"
                              opacity="0.85"
                            />
                          )}
                        </g>
                      )}
                    </svg>
                  </div>
                </Stack.Item>

                <Stack.Item>
                  <Flex justify="space-between" mb={0.5}>
                    <Box>
                      <b>Cauterization Heat</b>
                    </Box>
                    <Box bold style={{ color: heatColor }}>
                      {!holding
                        ? 'Ready'
                        : inSweetSpot
                          ? 'Release!'
                          : overheated
                            ? 'Overheat!'
                            : 'Heating...'}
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
                        width: `${Math.min(100, Math.max(0, heat))}%`,
                        height: '100%',
                        background: heatColor,
                        opacity: 0.45,
                      }}
                    />
                    <div
                      style={{
                        position: 'absolute',
                        left: `${Math.min(99, Math.max(1, heat))}%`,
                        transform: 'translateX(-50%)',
                        top: 0,
                        bottom: 0,
                        width: '4px',
                        background: '#ffffff',
                        boxShadow: `0 0 6px ${heatColor}`,
                        pointerEvents: 'none',
                      }}
                    />
                  </div>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
