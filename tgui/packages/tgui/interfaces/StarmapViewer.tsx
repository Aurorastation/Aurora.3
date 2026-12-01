import { NoticeBox } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { Starmap, type StarmapData } from './common/Starmap';

type StarmapViewerData = {
  starmap_x: number;
  starmap_y: number;
  starmap: StarmapData | null;
  starmap_error: string | null;
};

/** Read-only galactic starmap, e.g. for the stargazer hologram. */
export const StarmapViewer = () => {
  const { data } = useBackend<StarmapViewerData>();

  return (
    <Window width={760} height={880}>
      <Window.Content scrollable>
        {data.starmap ? (
          <Starmap
            starmap={data.starmap}
            position={[data.starmap_x, data.starmap_y]}
          />
        ) : (
          <NoticeBox danger>
            Starmap data unavailable.
            {data.starmap_error ? ` ${data.starmap_error}` : ''}
          </NoticeBox>
        )}
      </Window.Content>
    </Window>
  );
};
