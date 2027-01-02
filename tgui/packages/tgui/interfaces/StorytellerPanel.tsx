import { Box, Button, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export const StorytellerPanel = () => {
  const { act, data } = useBackend<{
    persistence_saving_enabled: BooleanLike;
  }>();
  const savingEnabled = !!data.persistence_saving_enabled;

  return (
    <Window theme="admin" width={440} height={330}>
      <Window.Content scrollable>
        <Section title="Creation Tools">
          <Button
            content="Create Object"
            icon="cube"
            onClick={() => act('create_object')}
          />
          <Button
            content="Create Turf"
            icon="square"
            onClick={() => act('create_turf')}
          />
          <Button
            content="Create Mob"
            icon="user"
            onClick={() => act('create_mob')}
          />
        </Section>
        <Section title="Actor Slots">
          <Button
            content="Open Actor Slot"
            icon="user-plus"
            onClick={() => act('open_actor_slot')}
          />
          <Button
            content="Close Actor Slot"
            icon="user-minus"
            onClick={() => act('close_actor_slot')}
          />
        </Section>
        <Section title="Response Teams">
          <Button
            content="Dispatch Response Team"
            icon="users"
            onClick={() => act('dispatch_response_team')}
          />
        </Section>
        <Section
          title="Persistence"
          buttons={
            <Button
              content="Disable Persistence Saving"
              color={savingEnabled ? 'bad' : undefined}
              disabled={!savingEnabled}
              icon={savingEnabled ? 'toggle-on' : 'toggle-off'}
              onClick={() => act('disable_persistence_saving')}
            />
          }
        >
          <Box color={savingEnabled ? 'good' : 'bad'}>
            Round-end saving is {savingEnabled ? 'enabled' : 'disabled'}.
          </Box>
        </Section>
      </Window.Content>
    </Window>
  );
};
