import { useMemo, useState } from 'react';
import { Box, Button, Icon, Section, Stack, Tabs } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';

type Outfit = { name: string; category: string };
type Views = { front: string; back: string };
type Item = { slot: string; name: string; count?: number };
type Preview = {
  name: string;
  views: Views;
  gear: Item[];
  role: string | null;
};
type Data = {
  target: string;
  species: string;
  outfits: Outfit[];
  current: Views;
  preview: Preview | null;
  revision: number;
};

const ALL = 'All outfits';

export function OutfitPicker() {
  const { act, data } = useBackend<Data>();
  const [category, setCategory] = useState(ALL);
  const [search, setSearch] = useState('');
  const [side, setSide] = useState<keyof Views>('front');
  const outfits = useMemo(
    () => [...data.outfits].sort((a, b) => a.name.localeCompare(b.name)),
    [data.outfits],
  );
  const query = search.trim().toLowerCase();
  const matches = outfits.filter(({ name, category }) =>
    `${name} ${category}`.toLowerCase().includes(query),
  );
  const counts = new Map<string, number>();
  for (const outfit of outfits) {
    counts.set(outfit.category, 0);
  }
  for (const outfit of matches) {
    counts.set(outfit.category, (counts.get(outfit.category) ?? 0) + 1);
  }
  const results = matches.filter(
    (outfit) => category === ALL || outfit.category === category,
  );
  const preview = results.some(({ name }) => name === data.preview?.name)
    ? data.preview
    : null;
  const select = (name: string) => act('select', { name });

  return (
    <Window width={960} height={630}>
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Section>
              <Stack align="center">
                <Stack.Item width="49%">
                  <SearchBar
                    autoFocus
                    query={search}
                    onSearch={setSearch}
                    placeholder="Search outfits and categories"
                    onEnter={() => results.length && select(results[0].name)}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="xmark"
                    tooltip="Clear filters"
                    disabled={!search && category === ALL}
                    onClick={() => {
                      setSearch('');
                      setCategory(ALL);
                    }}
                  />
                </Stack.Item>
                <Stack.Item grow textAlign="right">
                  <Icon name="user" /> <b>{data.target}</b>
                  <Box inline ml={1} color="label">
                    {data.species}
                  </Box>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Stack fill>
              <Stack.Item width="21%">
                <Section title="Categories" fill scrollable>
                  <Tabs vertical>
                    {[ALL, ...Array.from(counts.keys()).sort()].map((name) => (
                      <Tabs.Tab
                        key={name}
                        selected={name === category}
                        onClick={() => setCategory(name)}
                      >
                        <div className="OutfitPicker__category">
                          <span>{name}</span>
                          <span>{counts.get(name) ?? matches.length}</span>
                        </div>
                      </Tabs.Tab>
                    ))}
                  </Tabs>
                </Section>
              </Stack.Item>
              <Stack.Item width="32%">
                <Section
                  key={`${category}-${query}`}
                  title={`Outfits (${results.length})`}
                  fill
                  scrollable
                >
                  {results.map(({ name }) => (
                    <Button
                      key={name}
                      className="OutfitPicker__option"
                      fluid
                      color="transparent"
                      selected={name === preview?.name}
                      onClick={() => select(name)}
                    >
                      {name}
                    </Button>
                  ))}
                  {!results.length && (
                    <Box color="label">No outfits match these filters.</Box>
                  )}
                </Section>
              </Stack.Item>
              <Stack.Item grow>
                <Stack vertical fill>
                  <Stack.Item>
                    <Section
                      title="Appearance"
                      buttons={
                        <>
                          <Button
                            selected={side === 'front'}
                            onClick={() => setSide('front')}
                          >
                            Front
                          </Button>
                          <Button
                            selected={side === 'back'}
                            onClick={() => setSide('back')}
                          >
                            Back
                          </Button>
                        </>
                      }
                    >
                      <div className="OutfitPicker__views">
                        <div>
                          <img
                            src={`data:image/png;base64,${data.current[side]}`}
                            alt={`Current outfit, ${side}`}
                          />
                          Current
                        </div>
                        {preview && (
                          <div>
                            <img
                              src={`data:image/png;base64,${preview.views[side]}`}
                              alt={`${preview.name}, ${side}`}
                            />
                            Preview
                          </div>
                        )}
                      </div>
                    </Section>
                  </Stack.Item>
                  <Stack.Item grow>
                    <Section
                      key={data.revision}
                      title={preview?.name ?? 'Gear'}
                      fill
                      scrollable
                    >
                      {preview ? (
                        <Gear preview={preview} />
                      ) : (
                        <Box color="label">
                          Select an outfit to preview it and inspect its gear.
                        </Box>
                      )}
                    </Section>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Section>
              <Stack align="center">
                <Stack.Item grow color="average">
                  <Icon name="triangle-exclamation" /> Applying deletes
                  removable equipment and keeps existing implants.
                </Stack.Item>
                <Stack.Item>
                  <Button color="transparent" onClick={() => act('cancel')}>
                    Cancel
                  </Button>
                  <Button.Confirm
                    key={data.revision}
                    icon="shirt"
                    disabled={!preview}
                    confirmContent="Replace gear?"
                    onClick={() =>
                      preview &&
                      act('apply', {
                        name: preview.name,
                        revision: data.revision,
                      })
                    }
                  >
                    Apply outfit
                  </Button.Confirm>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function Gear({ preview }: { preview: Preview }) {
  const equipped = preview.gear.filter((item) => item.count === undefined);
  const packed = preview.gear.filter((item) => item.count !== undefined);
  return (
    <>
      {preview.role && (
        <Box color="average" mb={1}>
          Sets assigned role to {preview.role}.
        </Box>
      )}
      {!preview.gear.length && <Box>No standard gear.</Box>}
      <GearRows title="Equipment" items={equipped} />
      <GearRows title="Packed items" items={packed} />
      <Box color="label" mt={1}>
        Random items and special effects applied after dressing may vary.
      </Box>
    </>
  );
}

function GearRows({ title, items }: { title: string; items: Item[] }) {
  if (!items.length) {
    return null;
  }
  return (
    <>
      <Box bold my={0.5}>
        {title}
      </Box>
      {items.map(({ slot, name, count }, index) => (
        <div className="OutfitPicker__item" key={index}>
          <Box color="label">{slot}</Box>
          <div>
            {name}
            {!!count && count > 1 && <b> × {count}</b>}
          </div>
        </div>
      ))}
    </>
  );
}
