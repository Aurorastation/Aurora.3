import { Button, Section } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export const StorytellerPanel = () => {
  const { act } = useBackend();

  return (
    <Window theme="admin" width={440} height={265}>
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
        <Section title="Persistence">
          <Button
            content="Disable Persistence Saving"
            color="bad"
            icon="toggle-off"
            onClick={() => act('disable_persistence_saving')}
          />
        </Section>
      </Window.Content>
    </Window>
  );
};
