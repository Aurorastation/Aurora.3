import { useState } from 'react';
import { Button, LabeledList, NumberInput, Section } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  targetName: string;
  ratings: Record<string, number>;
  maxRating: number;
};

const ratingLabels: Record<string, string> = {
  melee: 'Melee',
  bullet: 'Ballistic',
  laser: 'Laser',
  energy: 'Energy',
  bomb: 'Blast',
  bio: 'Biological',
  rad: 'Radiation',
  acid: 'Acid',
  fire: 'Fire',
};

export function VVArmorEditor() {
  const { act, data } = useBackend<Data>();
  const { targetName, ratings, maxRating } = data;
  const [draft, setDraft] = useState<Record<string, number>>({});
  const changes = Object.fromEntries(
    Object.entries(draft).filter(([rating, value]) => value !== ratings[rating]),
  );

  return (
    <Window title="Modify Armor" width={480} height={440}>
      <Window.Content scrollable>
        <Section
          title={targetName}
          buttons={
            <>
              <Button
                icon="save"
                disabled={!Object.keys(changes).length}
                onClick={() => act('save', { values: changes })}
              >
                Save
              </Button>
              <Button onClick={() => act('cancel')}>Cancel</Button>
            </>
          }
        >
          <LabeledList>
            {Object.entries(ratings).map(([rating, value]) => (
              <LabeledList.Item key={rating} label={ratingLabels[rating] || rating}>
                <NumberInput
                  value={draft[rating] ?? value}
                  minValue={0}
                  maxValue={maxRating}
                  step={0.1}
                  width="85px"
                  onChange={(newValue) =>
                    setDraft((previous) => ({ ...previous, [rating]: newValue }))
                  }
                />
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
}
