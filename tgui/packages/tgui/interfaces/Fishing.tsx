import { useEffect, useState } from 'react';
import { Icon } from 'tgui-core/components';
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

const FishingStatus = ({ data }: { data: FishingData }) => {
  const { progress, quality, seconds } = data;
  const rating = quality > 1 ? 'Clean' : quality < 1 ? 'Poor' : 'Fair';

  return (
    <div className="Fishing__water" data-rating={rating}>
      <div className="Fishing__surface">
        <div className="Fishing__time" data-urgent={seconds <= 5}>
          <Icon name="hourglass-half" />
          {seconds}s
        </div>
        <div className="Fishing__mascot" aria-hidden="true">
          <div className="Fishing__fish">
            <Sprite state="fish" />
          </div>
          {rating === 'Clean' && <Icon name="heart" />}
        </div>
      </div>
      <div className="Fishing__rating">
        <Icon name="star" />
        {rating} catch
        <Icon name="star" />
      </div>
      <div className="Fishing__progress">
        <div
          className="Fishing__meter"
          role="progressbar"
          aria-label="Catch progress"
          aria-valuenow={progress}
        >
          <div style={{ width: `${progress}%` }} />
        </div>
        <span>{progress}%</span>
      </div>
    </div>
  );
};

const ReelGuide = ({
  data,
  direction,
}: {
  data: FishingData;
  direction: number;
}) => {
  const { auto_reel, bidirectional } = data;
  return (
    <div className="Fishing__guide">
      <div className="Fishing__mode">
        {!auto_reel && <Icon name="mouse" />}
        {auto_reel ? 'Auto reel' : 'Manual reel'}
      </div>
      {auto_reel ? (
        <>
          <Icon name="anchor" />
          <div>The reel follows the fish for you.</div>
          <div>Prized fish need manual reeling.</div>
        </>
      ) : (
        <>
          <div>
            Keep the fish inside the <strong>green bar</strong>!
          </div>
          <div className="Fishing__controls">
            <kbd data-held={direction === 1}>Hold left</kbd>
            <span>
              <Icon name="arrow-up" /> Lift
            </span>
            {bidirectional && (
              <>
                <kbd data-held={direction === -1}>Hold right</kbd>
                <span>
                  <Icon name="arrow-down" /> Lower
                </span>
              </>
            )}
            <kbd>Release</kbd>
            <span>
              <Icon name={bidirectional ? 'minus' : 'arrow-down'} />
              {bidirectional ? ' Hover' : ' Sink'}
            </span>
          </div>
        </>
      )}
    </div>
  );
};

export const Fishing = () => {
  const { act, data } = useBackend<FishingData>();
  const { auto_reel, bidirectional } = data;

  const [held, setHeld] = useState(0);

  useEffect(() => {
    act('ready');
    if (auto_reel) {
      return;
    }
    let direction = 0;
    const reel = (next: number) => {
      if (next !== direction) {
        direction = next;
        setHeld(next);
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
    <Window width={255} height={335} title="Fishing" theme="fishing">
      <Window.Content fitted className="Fishing">
        <FishingGauge data={data} />
        <div className="Fishing__panel">
          <FishingStatus data={data} />
          <ReelGuide data={data} direction={held} />
        </div>
      </Window.Content>
    </Window>
  );
};
