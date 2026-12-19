import { useEffect } from 'react';
import { Box, ProgressBar, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type FishingData = {
  fish: number;
  bait: number;
  bait_height: number;
  auto_reel: boolean;
  bidirectional: boolean;
  progress: number;
  quality: number;
  seconds: number;
};

// Azure Peak's 32x96 HUD uses the bottom 84 rows and a 76-pixel travel range.
const scale = 3;
const pixels = (position: number) => (position * 76) / 1000;

const Sprite = (props: { state: string; height?: number; clip?: number }) => (
  <div
    className={`fishing_hud32x96 ${props.state}`}
    style={{
      position: 'absolute',
      left: 0,
      top: 0,
      transform: `translateY(-${props.height || 0}px)`,
      transition: 'transform 100ms linear',
      clipPath: props.clip ? `inset(${props.clip}px 0 0 0)` : undefined,
    }}
  />
);

const FishingGauge = ({ data }: { data: FishingData }) => {
  const bottom = pixels(data.bait);
  const middle = Math.round(pixels(data.bait_height)) - 6;

  return (
    <div
      style={{
        width: 28 * scale,
        height: 84 * scale,
        overflow: 'hidden',
      }}
    >
      <div
        style={{
          position: 'relative',
          transformOrigin: 'top left',
          transform: `scale(${scale}) translateY(-12px)`,
          imageRendering: 'pixelated',
        }}
      >
        <Sprite state="background_default" />
        <Sprite state="frame_wood" />
        <Sprite state="bait_bottom" height={bottom} />
        {Array.from({ length: middle }, (_, offset) => (
          <Sprite key={offset} state="bait_bar" height={bottom + offset + 1} />
        ))}
        <Sprite state="bait_top" height={bottom + middle} />
        <Sprite state="fish" height={pixels(data.fish)} />
        <Sprite state="completion_overlay" clip={94 - data.progress * 0.8} />
      </div>
    </div>
  );
};

export const Fishing = () => {
  const { act, data } = useBackend<FishingData>();
  const { auto_reel, bidirectional, progress, quality, seconds } = data;
  const clean = quality > 1;
  const poor = quality < 1;
  const color = clean ? '#ffe14a' : poor ? '#f27566' : '#7cd783';

  useEffect(() => {
    act('ready');
    if (auto_reel) {
      return;
    }
    let direction = 0;
    const reel = (next: number) => {
      if (next !== direction) {
        direction = next;
        act('reel', { direction });
      }
    };
    const press = (event: MouseEvent) => {
      if (event.button === 0) {
        reel(1);
      } else if (event.button === 2 && bidirectional) {
        reel(-1);
      }
    };
    const release = () => reel(0);
    const preventMenu = (event: MouseEvent) => event.preventDefault();
    document.addEventListener('mousedown', press);
    document.addEventListener('mouseup', release);
    document.addEventListener('contextmenu', preventMenu);
    window.addEventListener('blur', release);
    return () => {
      document.removeEventListener('mousedown', press);
      document.removeEventListener('mouseup', release);
      document.removeEventListener('contextmenu', preventMenu);
      window.removeEventListener('blur', release);
    };
  }, [act, auto_reel, bidirectional]);

  return (
    <Window width={255} height={335} title="Fishing">
      <Window.Content>
        <Stack align="center" fill>
          <Stack.Item>
            <FishingGauge data={data} />
          </Stack.Item>
          <Stack.Item grow ml={1}>
            <Box color="label">{auto_reel ? 'Auto reel' : 'Manual reel'}</Box>
            <Box fontSize="2em" bold color={seconds <= 5 ? 'bad' : 'white'}>
              {seconds}s
            </Box>
            <Box mt={1} mb={0.5} color={color} bold>
              {clean ? 'Clean' : poor ? 'Poor' : 'Fair'} catch
            </Box>
            <ProgressBar color={color} value={progress / 100}>
              {progress}%
            </ProgressBar>
            <Box mt={1.5} lineHeight={1.4}>
              {auto_reel
                ? 'The reel is tracking the fish automatically.'
                : 'Keep the fish inside the green bar.'}
            </Box>
            {!auto_reel && (
              <Box mt={1} lineHeight={1.4}>
                Hold left click to lift.{' '}
                {bidirectional
                  ? 'Hold right click to lower. Release to hover.'
                  : 'Release to sink.'}
              </Box>
            )}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
