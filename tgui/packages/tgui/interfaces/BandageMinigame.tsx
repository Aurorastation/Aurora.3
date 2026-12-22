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

type WoundData = {
  id: string;
  desc: string;
  damageType?: string;
  damage: number;
  bleedRate: number;
  bleedEstimate?: string;
  baseBleedRate?: number;
  coverage: number;
  isBandaged: boolean;
  disinfected: boolean;
  x: number;
  y: number;
  angle?: number;
};

type BandageMinigameData = {
  patientName: string;
  limbName: string;
  nextLimbName?: string | null;
  totalBleedRate: number;
  totalBleedEstimate?: string;
  chargesLeft: number;
  wrapsInCharge: number;
  isAdvanced: boolean;
  disinfects?: boolean | number;
  spaceSuitObstructed: boolean | number;
  arteryCut?: boolean | number;
  skinColor: string;
  bloodColor: string;
  limbBurnDamage?: number;
  medicineSkill: number;
  userPain: number;
  allBandaged: boolean;
  wounds: WoundData[];
};

type WrapStrip = {
  id: number;
  y: number;
  angle: number;
  quality: 'good' | 'loose' | 'tight';
  bloody: boolean;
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

function pointToSegmentDist(
  px: number,
  py: number,
  x1: number,
  y1: number,
  x2: number,
  y2: number,
): number {
  const vx = x2 - x1;
  const vy = y2 - y1;
  const lenSq = vx * vx + vy * vy;
  if (lenSq <= 0.0001) return Math.hypot(px - x1, py - y1);
  const t = Math.max(0, Math.min(1, ((px - x1) * vx + (py - y1) * vy) / lenSq));
  return Math.hypot(px - (x1 + t * vx), py - (y1 + t * vy));
}

function getLimbPath(limbName: string, obstructed: boolean): string {
  const name = (limbName || '').toLowerCase();
  const pad = obstructed ? 6 : 0;
  if (name.includes('head')) {
    return `M ${120 - pad},16 C ${160 + pad},16 ${182 + pad},46 ${182 + pad},95 C ${182 + pad},142 ${158 + pad},174 ${140 + pad},188 L ${140 + pad},214 L ${100 - pad},214 L ${100 - pad},188 C ${82 - pad},174 ${58 - pad},142 ${58 - pad},95 C ${58 - pad},46 ${80 - pad},16 ${120 - pad},16 Z`;
  }
  if (
    name.includes('chest') ||
    name.includes('torso') ||
    name.includes('upper body')
  ) {
    // Broad shoulders tapering into ribcage and waist with neck collar
    return `M ${98 - pad},12 Q 120,24 ${142 + pad},12 L ${188 + pad},24 C ${204 + pad},32 ${208 + pad},60 ${202 + pad},95 L ${186 + pad},162 L ${178 + pad},210 L ${62 - pad},210 L ${54 - pad},162 L ${38 - pad},95 C ${32 - pad},60 ${36 - pad},32 ${52 - pad},24 Z`;
  }
  if (name.includes('groin') || name.includes('lower body')) {
    // Waist narrowing slightly, flaring over hips/pelvis, tapering at pelvic base
    return `M ${66 - pad},14 L ${174 + pad},14 C ${186 + pad},52 ${198 + pad},92 ${194 + pad},136 C ${188 + pad},176 ${168 + pad},204 ${144 + pad},210 L ${126},210 L ${120},192 L ${114},210 L ${96 - pad},210 C ${72 - pad},204 ${52 - pad},176 ${46 - pad},136 C ${42 - pad},92 ${54 - pad},52 ${66 - pad},14 Z`;
  }
  if (name.includes('hand')) {
    // Wrist + palm + thumb (mirrored for left vs right) + rounded finger mitten
    const isLeft = name.includes('left');
    if (isLeft) {
      return `M ${90 - pad},210 L ${88 - pad},162 C ${76 - pad},142 ${66 - pad},118 ${56 - pad},104 C ${48 - pad},94 ${58 - pad},82 ${68 - pad},92 L ${82 - pad},110 L ${82 - pad},44 C ${82 - pad},20 ${106},14 ${124},14 C ${146 + pad},14 ${162 + pad},24 ${162 + pad},48 L ${162 + pad},132 C ${162 + pad},152 ${154 + pad},162 ${150 + pad},168 L ${150 + pad},210 Z`;
    }
    return `M ${90 - pad},210 L ${90 - pad},168 C ${86 - pad},162 ${78 - pad},152 ${78 - pad},132 L ${78 - pad},48 C ${78 - pad},24 ${94 - pad},14 ${116},14 C ${134},14 ${158 + pad},20 ${158 + pad},44 L ${158 + pad},110 L ${172 + pad},92 C ${182 + pad},82 ${192 + pad},94 ${184 + pad},104 C ${174 + pad},118 ${164 + pad},142 ${152 + pad},162 L ${150 + pad},210 Z`;
  }
  if (name.includes('foot')) {
    // Ankle tapering into arched foot and rounded toe box
    const isLeft = name.includes('left');
    if (isLeft) {
      return `M ${88 - pad},12 L ${146 + pad},12 L ${150 + pad},96 C ${156 + pad},132 ${176 + pad},162 ${176 + pad},188 C ${176 + pad},204 ${156 + pad},212 ${120},212 C ${88 - pad},212 ${74 - pad},202 ${74 - pad},182 C ${74 - pad},154 ${84 - pad},124 ${86 - pad},92 Z`;
    }
    return `M ${94 - pad},12 L ${152 + pad},12 L ${154 + pad},92 C ${156 + pad},124 ${166 + pad},154 ${166 + pad},182 C ${166 + pad},202 ${152 + pad},212 ${120},212 C ${84 - pad},212 ${64 - pad},204 ${64 - pad},188 C ${64 - pad},162 ${84 - pad},132 ${90 - pad},96 Z`;
  }
  if (name.includes('leg')) {
    return `M ${74 - pad},8 L ${166 + pad},8 C ${174 + pad},55 ${172 + pad},105 ${162 + pad},145 C ${156 + pad},175 ${158 + pad},196 ${160 + pad},212 L ${80 - pad},212 C ${82 - pad},196 ${84 - pad},175 ${78 - pad},145 C ${68 - pad},105 ${66 - pad},55 ${74 - pad},8 Z`;
  }
  // Default arm contour
  return `M ${80 - pad},8 L ${160 + pad},8 C ${166 + pad},55 ${164 + pad},105 ${154 + pad},150 C ${150 + pad},174 ${152 + pad},196 ${152 + pad},212 L ${88 - pad},212 C ${88 - pad},196 ${90 - pad},174 ${86 - pad},150 C ${76 - pad},105 ${74 - pad},55 ${80 - pad},8 Z`;
}

export const BandageMinigame = () => {
  const { act, data } = useBackend<BandageMinigameData>();
  const {
    patientName,
    limbName,
    nextLimbName,
    totalBleedRate = 0,
    totalBleedEstimate = 'None',
    chargesLeft = 0,
    wrapsInCharge = 0,
    isAdvanced,
    disinfects,
    spaceSuitObstructed,
    arteryCut = false,
    skinColor = '#d49f85',
    bloodColor = '#a10808',
    limbBurnDamage = 0,
    medicineSkill = 0,
    userPain = 0,
    allBandaged,
    wounds = [],
  } = data;

  const isObstructed = Boolean(spaceSuitObstructed);
  const hasArteryCut = Boolean(arteryCut);
  const isCensored = true;
  const canvasRef = useRef<HTMLDivElement>(null);
  const mousePosRef = useRef<{ x: number; y: number } | null>(null);
  const cursorPosRef = useRef<{ x: number; y: number }>({ x: 50, y: 50 });
  const draggingRef = useRef(false);
  const startSideRef = useRef<'left' | 'right' | null>(null);
  const startPosRef = useRef<{ x: number; y: number } | null>(null);
  const tensionRef = useRef(0);

  const [hovering, setHovering] = useState(false);
  const [dragging, setDragging] = useState(false);
  const [mousePos, setMousePos] = useState<{ x: number; y: number } | null>(
    null,
  );
  const [cursorPos, setCursorPos] = useState<{ x: number; y: number }>({
    x: 50,
    y: 50,
  });
  const [startPos, setStartPos] = useState<{ x: number; y: number } | null>(
    null,
  );
  const [tension, setTension] = useState(0);
  const [feedback, setFeedback] = useState<string>(
    'Click & drag across the limb from side to side over a wound to wrap it.',
  );
  const [feedbackColor, setFeedbackColor] = useState<string>('grey');
  const [strips, setStrips] = useState<WrapStrip[]>([]);
  const [selectedWoundId, setSelectedWoundId] = useState<string | null>(null);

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
    setStrips([]);
    setSelectedWoundId(null);
    setFeedback(
      'Click & drag across the limb from side to side over a wound to wrap it.',
    );
    setFeedbackColor('grey');
  }, [limbName]);

  const sweetMin = isObstructed
    ? Math.max(44, 52 - medicineSkill * 2)
    : Math.max(30, 42 - medicineSkill * 3);
  const sweetMax = isObstructed
    ? Math.min(70, 62 + medicineSkill * 2)
    : Math.min(86, 72 + medicineSkill * 3);

  const activeWound =
    wounds.find((w) => w.id === selectedWoundId && !w.isBandaged) ||
    wounds.find((w) => !w.isBandaged) ||
    wounds[0];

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

        const movedDist = Math.hypot(nx - cur.x, ny - cur.y);
        cursorPosRef.current = { x: nx, y: ny };
        setCursorPos({ x: nx, y: ny });

        if (draggingRef.current) {
          const instSpeed = dt > 0 ? movedDist / dt : 0;
          const speedRatio = Math.min(1, instSpeed / maxSpeed);
          const suitDrift = isObstructed
            ? Math.sin(now * 0.004) * 3.5
            : 0;
          const targetTension =
            20 + speedRatio * (isObstructed ? 74 : 68) + suitDrift;
          const alpha = 1 - Math.exp(-2.4 * dt);
          const nextTension = Math.max(
            10,
            Math.min(
              100,
              tensionRef.current + (targetTension - tensionRef.current) * alpha,
            ),
          );
          tensionRef.current = nextTension;
          setTension(nextTension);

          const sSide = startSideRef.current;
          const sPos = startPosRef.current;
          const crossedRight = sSide === 'left' && nx >= 68;
          const crossedLeft = sSide === 'right' && nx <= 32;

          if ((crossedRight || crossedLeft) && sPos) {
            let tensionQuality = 0.45;
            let overtight = false;
            let stripQuality: 'good' | 'loose' | 'tight' = 'loose';
            let tensionMsg = '';
            let nextColor = 'orange';

            if (nextTension >= sweetMin && nextTension <= sweetMax) {
              tensionQuality = 1.0;
              stripQuality = 'good';
              tensionMsg = 'Firm, clean wrap!';
              nextColor = 'green';
            } else if (nextTension > sweetMax) {
              tensionQuality = 0.6;
              overtight = true;
              stripQuality = 'tight';
              tensionMsg = 'Too tight! You pinched the wound!';
              nextColor = 'red';
            } else {
              tensionQuality = 0.4;
              stripQuality = 'loose';
              tensionMsg = 'Too loose — pull a bit brisker for firm pressure.';
              nextColor = 'orange';
            }

            const midY = (sPos.y + ny) / 2;
            const crossedWounds = wounds
              .map((w) => ({
                wound: w,
                dist: pointToSegmentDist(w.x, w.y, sPos.x, sPos.y, nx, ny),
              }))
              .filter((entry) => entry.dist <= 22)
              .sort((a, b) => a.dist - b.dist);

            if (!crossedWounds.length) {
              setFeedback(
                'Missed the wound! Drag directly across a bleeding spot.',
              );
              setFeedbackColor('orange');
            } else {
              const wrapsPayload = crossedWounds.map(({ wound, dist }) => {
                const accuracy =
                  dist <= 7
                    ? 1.0
                    : Math.max(0.25, 1.0 - ((dist - 7) / 15) * 0.75);
                return {
                  woundId: wound.id,
                  quality: Math.max(
                    0.15,
                    Math.min(1.0, tensionQuality * accuracy),
                  ),
                };
              });

              const anyUnsealed = crossedWounds.some(
                ({ wound }) =>
                  !wound.isBandaged ||
                  (Boolean(disinfects ?? isAdvanced) && !wound.disinfected),
              );
              const bestDist = crossedWounds[0].dist;

              if (!anyUnsealed) {
                setFeedback('You overwrapped an already-sealed wound!');
                setFeedbackColor('orange');
              } else if (crossedWounds.length > 1 && nextColor === 'green') {
                setFeedback(
                  `Great wrap! Covered ${crossedWounds.length} wounds in one pass.`,
                );
                setFeedbackColor('green');
              } else if (bestDist > 7 && nextColor === 'green') {
                setFeedback(
                  'Good tension, but slightly off-center from the wound.',
                );
                setFeedbackColor('average');
              } else if (bestDist <= 7 && nextColor === 'green') {
                setFeedback('Direct hit! Firm wrap slowed bleeding.');
                setFeedbackColor('green');
              } else {
                setFeedback(tensionMsg);
                setFeedbackColor(nextColor);
              }

              setSelectedWoundId(crossedWounds[0].wound.id);
              act('wrap', {
                wraps: wrapsPayload,
                overtight,
              });
            }

            const angle =
              (Math.atan2(ny - sPos.y, nx - sPos.x) * 180) / Math.PI;
            setStrips((prev) => [
              ...prev.slice(-15),
              {
                id: Date.now() + Math.random(),
                y: midY,
                angle: Math.max(-18, Math.min(18, angle)),
                quality: stripQuality,
                bloody: crossedWounds.some(({ wound }) => wound.bleedRate > 0),
              },
            ]);

            const nextSide = crossedRight ? 'right' : 'left';
            startSideRef.current = nextSide;
            startPosRef.current = { x: nx, y: ny };
            setStartPos({ x: nx, y: ny });
            const carryTension = Math.max(35, nextTension * 0.72);
            tensionRef.current = carryTension;
            setTension(carryTension);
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
    isObstructed,
    sweetMin,
    sweetMax,
    wounds,
    isAdvanced,
  ]);

  const handlePointerEnter = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    setHovering(true);
    mousePosRef.current = pos;
    setMousePos(pos);
    if (!draggingRef.current) {
      cursorPosRef.current = pos;
      setCursorPos(pos);
    }
  };

  const handlePointerLeave = () => {
    setHovering(false);
    if (!draggingRef.current) {
      mousePosRef.current = null;
      setMousePos(null);
    }
  };

  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (allBandaged || chargesLeft <= 0) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
    const cur = cursorPosRef.current;
    draggingRef.current = true;
    setDragging(true);
    startPosRef.current = cur;
    setStartPos(cur);
    tensionRef.current = 25;
    setTension(25);
    if (cur.x <= 42) {
      startSideRef.current = 'left';
    } else if (cur.x >= 58) {
      startSideRef.current = 'right';
    } else {
      startSideRef.current = cur.x < 50 ? 'left' : 'right';
    }
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const pos = getRelPos(e);
    mousePosRef.current = pos;
    setMousePos(pos);
  };

  const handlePointerUp = () => {
    draggingRef.current = false;
    setDragging(false);
    startSideRef.current = null;
    startPosRef.current = null;
    setStartPos(null);
    tensionRef.current = 0;
    setTension(0);
  };

  const displaySkin = isCensored ? '#556578' : skinColor;
  const skinHighlight = adjustHex(displaySkin, 1.08, 12);
  const skinShadow = adjustHex(displaySkin, 0.72, 0);
  const skinStroke = adjustHex(displaySkin, 0.5, 0);
  const bloodDark = adjustHex(bloodColor, 0.48, 0);
  const bloodBright = adjustHex(bloodColor, 1.25, 16);
  const limbPath = getLimbPath(limbName, isObstructed);

  const inSweetSpot = tension >= sweetMin && tension <= sweetMax;
  const tooTight = tension > sweetMax;
  const tensionColor = inSweetSpot
    ? '#48c774'
    : tooTight
      ? '#f14668'
      : '#ffdd57';

  return (
    <Window
      width={540}
      height={575}
      title={`Bandaging ${patientName}'s ${limbName}`}
    >
      <Window.Content>
        <style>{`
          @keyframes bloodDrip {
            0% { transform: translateY(0px); opacity: 0.95; }
            80% { opacity: 0.75; }
            100% { transform: translateY(22px); opacity: 0; }
          }
          @keyframes targetPulse {
            0%, 100% { transform: scale(1); opacity: 0.85; }
            50% { transform: scale(1.14); opacity: 0.45; }
          }
        `}</style>
        <Stack vertical fill>
          <Stack.Item>
            <Section>
              <Flex justify="space-between" align="center">
                <Box>
                  <b>Limb:</b> {limbName} | <b>Bleed Est.:</b>{' '}
                  <Box
                    as="span"
                    color={totalBleedRate > 0 ? 'bad' : 'good'}
                    bold
                  >
                    {totalBleedEstimate}
                  </Box>
                </Box>
                <Box>
                  <b>{isAdvanced ? 'Trauma Kit' : 'Bandage'}:</b>{' '}
                  {chargesLeft} left ({wrapsInCharge}/3 wraps)
                </Box>
              </Flex>
            </Section>
          </Stack.Item>

          <Stack.Item grow>
            <Section
              title="Wrap the Limb"
              fill
              buttons={
                <>
                  {Boolean(nextLimbName) && (
                    <Button
                      icon="arrow-right"
                      color={allBandaged ? 'good' : 'default'}
                      disabled={chargesLeft <= 0}
                      onClick={() => act('next_limb')}
                    >
                      Next: {nextLimbName}
                    </Button>
                  )}
                  <Button
                    icon="check"
                    color={allBandaged && !nextLimbName ? 'good' : 'default'}
                    onClick={() => act('finish')}
                  >
                    {allBandaged ? 'Done' : 'Stop Early'}
                  </Button>
                </>
              }
            >
              <Stack vertical fill>
                <Stack.Item>
                  {isObstructed && (
                    <NoticeBox color="orange">
                      Space Suit Obstruction: Tight tension sweet spot &amp;
                      reduced wrap efficiency!
                    </NoticeBox>
                  )}
                  {hasArteryCut && (
                    <NoticeBox color="red">
                      Severed Artery: Bleeding is resistant to bandaging and
                      cannot be fully stopped without surgery!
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
                      height: '230px',
                      background:
                        'radial-gradient(circle at 50% 45%, #1d2530 0%, #0f1318 100%)',
                      border: '1px solid #354150',
                      borderRadius: '6px',
                      overflow: 'hidden',
                      cursor: allBandaged ? 'default' : 'none',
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
                          id="medGrid"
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
                        <pattern
                          id="gauzeWeave"
                          width="6"
                          height="6"
                          patternUnits="userSpaceOnUse"
                        >
                          <rect width="6" height="6" fill="#ebe7dc" />
                          <path
                            d="M 0 3 L 6 3 M 3 0 L 3 6"
                            stroke="rgba(180, 172, 156, 0.45)"
                            strokeWidth="0.7"
                          />
                        </pattern>
                        <pattern
                          id="advGauzeWeave"
                          width="6"
                          height="6"
                          patternUnits="userSpaceOnUse"
                        >
                          <rect width="6" height="6" fill="#d9eefc" />
                          <path
                            d="M 0 3 L 6 3 M 3 0 L 3 6"
                            stroke="rgba(120, 175, 215, 0.45)"
                            strokeWidth="0.7"
                          />
                        </pattern>
                        <linearGradient
                          id="limbGrad"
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
                        <linearGradient
                          id="suitGrad"
                          x1="0%"
                          y1="0%"
                          x2="100%"
                          y2="0%"
                        >
                          <stop offset="0%" stopColor="#3c444f" />
                          <stop offset="30%" stopColor="#697484" />
                          <stop offset="52%" stopColor="#8995a6" />
                          <stop offset="78%" stopColor="#5d6675" />
                          <stop offset="100%" stopColor="#363d47" />
                        </linearGradient>
                        <clipPath id="limbClip">
                          <path d={limbPath} />
                        </clipPath>
                      </defs>

                      {/* Background medical grid */}
                      <rect width="240" height="220" fill="url(#medGrid)" />

                      {/* Left & Right wrap anchor guides */}
                      <line
                        x1="64"
                        y1="0"
                        x2="64"
                        y2="220"
                        stroke="rgba(255,255,255,0.12)"
                        strokeDasharray="4 4"
                      />
                      <line
                        x1="176"
                        y1="0"
                        x2="176"
                        y2="220"
                        stroke="rgba(255,255,255,0.12)"
                        strokeDasharray="4 4"
                      />

                      {/* Limb Shadow */}
                      <path
                        d={limbPath}
                        transform="translate(3, 4)"
                        fill="rgba(0,0,0,0.45)"
                      />

                      {/* Limb Base */}
                      <path
                        d={limbPath}
                        fill={isObstructed ? 'url(#suitGrad)' : 'url(#limbGrad)'}
                        stroke={isObstructed ? '#c88a36' : skinStroke}
                        strokeWidth={isObstructed ? '2.5' : '1.8'}
                      />

                      {/* Clipped interior details: suit ribbing, wounds, blood, bandages */}
                      <g clipPath="url(#limbClip)">
                        {isObstructed && (
                          <g opacity="0.28">
                            {[35, 65, 95, 125, 155, 185].map((yPos) => (
                              <line
                                key={yPos}
                                x1="30"
                                y1={yPos}
                                x2="210"
                                y2={yPos}
                                stroke="#1d2228"
                                strokeWidth="3"
                              />
                            ))}
                          </g>
                        )}

                        {/* General limb burn scorching / soot */}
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

                        {/* Bloodstains & trickle trails on limb from bleeding wounds */}
                        {!isCensored &&
                          wounds.map((w) => {
                          const hadBleed =
                            w.bleedRate > 0 || (w.baseBleedRate || 0) > 0;
                          if (!hadBleed) return null;
                          const wx = (w.x / 100) * 240;
                          const wy = (w.y / 100) * 220;
                          const stainScale = Math.min(1.6, 0.65 + w.damage / 40);
                          return (
                            <g
                              key={`stain-${w.id}`}
                              opacity={w.isBandaged ? 0.35 : 0.6}
                            >
                              <ellipse
                                cx={wx + 3}
                                cy={wy + 6}
                                rx={16 * stainScale}
                                ry={10 * stainScale}
                                fill={bloodDark}
                              />
                              <path
                                d={`M ${wx - 5},${wy + 4} Q ${wx - 7},${wy + 26 * stainScale} ${wx - 3},${wy + 42 * stainScale} Q ${wx},${wy + 24 * stainScale} ${wx + 2},${wy + 5} Z`}
                                fill={bloodColor}
                                opacity="0.72"
                              />
                              <path
                                d={`M ${wx + 4},${wy + 3} Q ${wx + 7},${wy + 18 * stainScale} ${wx + 5},${wy + 30 * stainScale} Q ${wx + 3},${wy + 16 * stainScale} ${wx + 1},${wy + 3} Z`}
                                fill={bloodDark}
                                opacity="0.75"
                              />
                            </g>
                          );
                        })}

                        {/* Wounds */}
                        {wounds.map((w) => {
                          const wx = (w.x / 100) * 240;
                          const wy = (w.y / 100) * 220;
                          const wSize = Math.min(28, 10 + w.damage * 0.25);
                          const isTarget = activeWound?.id === w.id;
                          const angle = w.angle || 0;
                          const dType = (w.damageType || '').toLowerCase();
                          const descLower = (w.desc || '').toLowerCase();
                          const isBurn =
                            dType === 'burn' ||
                            dType === 'laser' ||
                            descLower.includes('burn') ||
                            descLower.includes('carbonis');
                          const isBruise = dType === 'bruise';
                          const isPierce = dType === 'pierce';

                          return (
                            <g key={w.id}>
                              {isCensored ? (
                                <g transform={`translate(${wx}, ${wy})`}>
                                  <circle
                                    r={Math.max(10, wSize * 0.72)}
                                    fill={
                                      w.isBandaged
                                        ? 'rgba(72, 199, 116, 0.22)'
                                        : 'rgba(245, 158, 11, 0.28)'
                                    }
                                    stroke={
                                      w.isBandaged ? '#48c774' : '#f59e0b'
                                    }
                                    strokeWidth="1.6"
                                    strokeDasharray={
                                      w.isBandaged ? 'none' : '4 2'
                                    }
                                  />
                                  <circle
                                    r="3"
                                    fill={
                                      w.isBandaged ? '#48c774' : '#fbbf24'
                                    }
                                  />
                                </g>
                              ) : (
                                <>
                                  <g
                                    transform={`translate(${wx}, ${wy}) rotate(${angle})`}
                                    opacity={w.isBandaged ? 0.35 : 0.96}
                                  >
                                {isBurn ? (
                                  /* Carbonized / laser burn eschar */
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
                                ) : isBruise ? (
                                  /* Mottled contusion */
                                  <g>
                                    <ellipse
                                      rx={wSize * 1.15}
                                      ry={wSize * 0.75}
                                      fill="#5c4d28"
                                      opacity="0.35"
                                    />
                                    <ellipse
                                      rx={wSize * 0.9}
                                      ry={wSize * 0.58}
                                      fill="#45214a"
                                      opacity="0.68"
                                    />
                                    <ellipse
                                      cx={wSize * 0.15}
                                      cy={-wSize * 0.08}
                                      rx={wSize * 0.5}
                                      ry={wSize * 0.3}
                                      fill={bloodDark}
                                      opacity="0.55"
                                    />
                                  </g>
                                ) : isPierce ? (
                                  /* Deep puncture crater */
                                  <g>
                                    <circle
                                      r={wSize * 0.62}
                                      fill={adjustHex(skinColor, 0.65)}
                                      opacity="0.6"
                                    />
                                    <circle
                                      r={wSize * 0.45}
                                      fill={bloodColor}
                                    />
                                    <circle
                                      r={wSize * 0.24}
                                      fill={bloodDark}
                                      stroke={bloodBright}
                                      strokeWidth="0.9"
                                    />
                                  </g>
                                ) : (
                                  /* Jagged laceration / cut */
                                  <g>
                                    <ellipse
                                      rx={wSize * 1.05}
                                      ry={wSize * 0.44}
                                      fill={adjustHex(skinColor, 0.72)}
                                      opacity="0.6"
                                    />
                                    <path
                                      d={`M ${-wSize},0 Q ${-wSize * 0.35},${-wSize * 0.34} 0,${-wSize * 0.14} Q ${wSize * 0.45},${-wSize * 0.32} ${wSize},0 Q ${wSize * 0.45},${wSize * 0.3} 0,${wSize * 0.18} Q ${-wSize * 0.4},${wSize * 0.32} ${-wSize},0 Z`}
                                      fill={bloodColor}
                                      stroke={bloodBright}
                                      strokeWidth="0.8"
                                    />
                                    <path
                                      d={`M ${-wSize * 0.75},0 Q 0,${-wSize * 0.14} ${wSize * 0.75},0 Q 0,${wSize * 0.14} ${-wSize * 0.75},0 Z`}
                                      fill={bloodDark}
                                    />
                                    <line
                                      x1={-wSize * 0.45}
                                      y1={-wSize * 0.05}
                                      x2={wSize * 0.25}
                                      y2={-wSize * 0.08}
                                      stroke="rgba(255,255,255,0.35)"
                                      strokeWidth="0.8"
                                      strokeLinecap="round"
                                    />
                                  </g>
                                )}
                              </g>
                              {/* Animated blood droplets if bleeding */}
                              {w.bleedRate > 0 && (
                                <g>
                                  <circle
                                    cx={wx - 3}
                                    cy={wy + 4}
                                    r="2.2"
                                    fill={bloodBright}
                                    style={{
                                      animation:
                                        'bloodDrip 1.1s ease-in infinite',
                                    }}
                                  />
                                  <circle
                                    cx={wx + 4}
                                    cy={wy + 2}
                                    r="1.8"
                                    fill={bloodColor}
                                    style={{
                                      animation:
                                        'bloodDrip 1.4s ease-in 0.45s infinite',
                                    }}
                                  />
                                </g>
                              )}
                              </>
                              )}
                              {/* Target reticle */}
                              {isTarget && !w.isBandaged && (
                                <ellipse
                                  cx={wx}
                                  cy={wy}
                                  rx={wSize + 4}
                                  ry={wSize * 0.48 + 4}
                                  fill="none"
                                  stroke="#ffd166"
                                  strokeWidth="1.4"
                                  strokeDasharray="3 2"
                                  style={{
                                    transformOrigin: `${wx}px ${wy}px`,
                                    animation:
                                      'targetPulse 1.4s ease-in-out infinite',
                                  }}
                                />
                              )}
                            </g>
                          );
                        })}

                        {/* Wrapped Bandage Strips (clipped cleanly to limb!) */}
                        {strips.map((s) => {
                          const sy = (s.y / 100) * 220;
                          return (
                            <g
                              key={s.id}
                              transform={`translate(120, ${sy}) rotate(${s.angle})`}
                            >
                              <rect
                                x="-105"
                                y="-9"
                                width="210"
                                height="18"
                                fill={
                                  isAdvanced
                                    ? 'url(#advGauzeWeave)'
                                    : 'url(#gauzeWeave)'
                                }
                                stroke="rgba(0,0,0,0.28)"
                                strokeWidth="0.9"
                              />
                              {!isCensored && s.bloody && (
                                <ellipse
                                  cx="0"
                                  cy="0"
                                  rx="24"
                                  ry="6"
                                  fill={bloodColor}
                                  opacity="0.22"
                                />
                              )}
                            </g>
                          );
                        })}
                      </g>

                      {/* Active Drag Bandage Ribbon */}
                      {dragging && startPos && (
                        <line
                          x1={(startPos.x / 100) * 240}
                          y1={(startPos.y / 100) * 220}
                          x2={(cursorPos.x / 100) * 240}
                          y2={(cursorPos.y / 100) * 220}
                          stroke={tensionColor}
                          strokeWidth="10"
                          strokeLinecap="round"
                          strokeOpacity="0.65"
                        />
                      )}

                      {/* Mouse Target Crosshair (shows where mouse is vs lagged hand) */}
                      {!allBandaged && (hovering || dragging) && mousePos && (
                        <g opacity="0.45">
                          <circle
                            cx={(mousePos.x / 100) * 240}
                            cy={(mousePos.y / 100) * 220}
                            r="4"
                            fill="none"
                            stroke="#ffffff"
                            strokeWidth="1"
                          />
                        </g>
                      )}

                      {/* Physical Gauze Roll Cursor (lagged + pain-jittered) */}
                      {!allBandaged && (hovering || dragging) && (
                        <g
                          transform={`translate(${(cursorPos.x / 100) * 240}, ${(cursorPos.y / 100) * 220}) rotate(-22)`}
                        >
                          {/* Subtle drop shadow */}
                          <ellipse
                            cx="1"
                            cy="9"
                            rx="12"
                            ry="5"
                            fill="rgba(0,0,0,0.45)"
                          />
                          {/* Unrolling gauze tail */}
                          {!dragging && (
                            <path
                              d="M -7,5 Q -15,9 -20,14 L -15,17 Q -10,12 -2,9 Z"
                              fill={isAdvanced ? '#cfe6f7' : '#e5dfd0'}
                              stroke="rgba(0,0,0,0.28)"
                              strokeWidth="0.8"
                            />
                          )}
                          {/* Cylindrical gauze roll body */}
                          <path
                            d="M -8,-7 L 8,-7 A 5,8 0 0,1 8,9 L -8,9 Z"
                            fill={
                              isAdvanced
                                ? 'url(#advGauzeWeave)'
                                : 'url(#gauzeWeave)'
                            }
                            stroke={dragging ? tensionColor : '#6e6a60'}
                            strokeWidth={dragging ? '1.8' : '1.2'}
                          />
                          {/* Cylindrical highlight & bottom shading */}
                          <path
                            d="M -7,-5 L 7,-5 L 7,-1 L -7,-1 Z"
                            fill="rgba(255,255,255,0.35)"
                          />
                          <path
                            d="M -7,4 L 7,4 L 7,8.5 L -7,8.5 Z"
                            fill="rgba(0,0,0,0.14)"
                          />
                          {/* Medical stripe on advanced trauma kit roll */}
                          {isAdvanced && (
                            <line
                              x1="-2"
                              y1="-6.5"
                              x2="-2"
                              y2="8.5"
                              stroke="#3b82f6"
                              strokeWidth="2"
                              opacity="0.7"
                            />
                          )}
                          {/* Roll end-cap with concentric spiral & cardboard core */}
                          <ellipse
                            cx="-8"
                            cy="1"
                            rx="5.2"
                            ry="8"
                            fill={isAdvanced ? '#cde3f5' : '#e4decb'}
                            stroke={dragging ? tensionColor : '#6e6a60'}
                            strokeWidth={dragging ? '1.8' : '1.2'}
                          />
                          <ellipse
                            cx="-8"
                            cy="1"
                            rx="3.4"
                            ry="5.3"
                            fill="none"
                            stroke="rgba(120,112,96,0.55)"
                            strokeWidth="0.9"
                          />
                          <ellipse
                            cx="-8"
                            cy="1"
                            rx="1.7"
                            ry="2.8"
                            fill="#9c8a70"
                            stroke="rgba(75,65,52,0.75)"
                            strokeWidth="0.7"
                          />
                        </g>
                      )}
                    </svg>
                  </div>
                </Stack.Item>

                <Stack.Item>
                  <Flex justify="space-between" mb={0.5}>
                    <Box>
                      <b>Wrap Tension</b>
                    </Box>
                    <Box bold style={{ color: tensionColor }}>
                      {!dragging
                        ? 'Ready'
                        : inSweetSpot
                          ? 'Firm'
                          : tooTight
                            ? 'Too Tight'
                            : 'Too Loose'}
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
                    {/* Sweet spot highlight band */}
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
                    {/* Current tension fill */}
                    <div
                      style={{
                        width: `${Math.min(100, Math.max(0, tension))}%`,
                        height: '100%',
                        background: tensionColor,
                        opacity: 0.45,
                      }}
                    />
                    {/* Tension indicator bar / needle */}
                    <div
                      style={{
                        position: 'absolute',
                        left: `${Math.min(99, Math.max(1, tension))}%`,
                        transform: 'translateX(-50%)',
                        top: 0,
                        bottom: 0,
                        width: '4px',
                        background: '#ffffff',
                        boxShadow: `0 0 6px ${tensionColor}`,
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
                  const statusLabel = w.isBandaged
                    ? 'Sealed'
                    : w.bleedRate > 0
                      ? 'Bleeding'
                      : 'Clotted';
                  const statusColor = w.isBandaged
                    ? 'good'
                    : w.bleedRate > 0
                      ? 'bad'
                      : 'average';
                  return (
                    <Stack.Item key={w.id}>
                      <Flex align="center" justify="space-between" gap={1}>
                        <Box width="45%">
                          {w.desc}{' '}
                          <Box as="span" color="grey">
                            ({w.bleedEstimate || 'None'})
                          </Box>
                        </Box>
                        <Box width="40%">
                          <div
                            style={{
                              position: 'relative',
                              height: '16px',
                              background: '#161b22',
                              border: '1px solid #3c4654',
                              borderRadius: '3px',
                              overflow: 'hidden',
                            }}
                          >
                            <div
                              style={{
                                width: `${w.coverage}%`,
                                height: '100%',
                                background: w.isBandaged
                                  ? '#48c774'
                                  : '#d9534f',
                              }}
                            />
                            <div
                              style={{
                                position: 'absolute',
                                inset: 0,
                                display: 'flex',
                                alignItems: 'center',
                                justifyContent: 'center',
                                fontSize: '11px',
                                fontWeight: 'bold',
                                color: '#ffffff',
                              }}
                            >
                              {w.coverage}%
                            </div>
                          </div>
                        </Box>
                        <Box width="15%" textAlign="right" color={statusColor}>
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
