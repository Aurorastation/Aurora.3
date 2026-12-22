import { useRef, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  NumberInput,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';

const PAGE_SIZE = 40;

type Recipe = {
  id: string;
  title: string;
  category: string;
  variants: Variant[];
};

type Variant = {
  id: string;
  material?: string;
  ingredients: string;
  tool?: string;
  skills?: string;
  sprite: string;
  yield: number;
  time: number;
};

type CraftingData = {
  recipes: Recipe[];
  icons: Record<string, string>;
  busy: BooleanLike;
  available: Record<string, number>;
  blocked: Record<string, string>;
};

export function Crafting() {
  return (
    <Window width={810} height={635}>
      <Window.Content>
        <Catalog />
      </Window.Content>
    </Window>
  );
}

function Catalog() {
  const [pins, setPins] = useState<string[]>([]);
  const { data } = useBackend<CraftingData>();
  const { recipes, available, blocked, busy } = data;
  const [choices, setChoices] = useState<Record<string, string>>({});
  const [category, setCategory] = useState('All');
  const [query, setQuery] = useState('');
  const [readyOnly, setReadyOnly] = useState(false);
  const [limit, setLimit] = useState(PAGE_SIZE);
  const resultsPanel = useRef<HTMLDivElement>(null);
  function resetResults() {
    setLimit(PAGE_SIZE);
    if (resultsPanel.current) {
      resultsPanel.current.scrollTop = 0;
    }
  }
  const categories = Array.from(new Set(recipes.map((r) => r.category))).sort();
  const search = query.trim().toLowerCase();
  // Match each material independently so a tool or material search selects
  // the correct variant, while counts and pins always refer to the product.
  const matches = recipes.flatMap((recipe) => {
    const variants = recipe.variants.filter((variant) => {
      const { id, material, ingredients, tool, skills } = variant;
      return (
        (!readyOnly || available[id]) &&
        (!search ||
          [material, recipe.title, recipe.category, ingredients, tool, skills]
            .join(' ')
            .toLowerCase()
            .includes(search))
      );
    });
    return variants.length ? [{ ...recipe, variants }] : [];
  });
  const inGroup = (recipe: Recipe, group: string) =>
    group === 'All' ||
    (group === 'Pinned' ? pins.includes(recipe.id) : recipe.category === group);
  const results = matches.filter((r) => inGroup(r, category));
  return (
    <Stack fill vertical>
      <Stack.Item>
        <Section>
          <Stack align="center">
            <Stack.Item grow>
              <SearchBar
                query={query}
                placeholder="Search recipes, materials and tools"
                onSearch={(value) => {
                  setQuery(value);
                  resetResults();
                }}
              />
            </Stack.Item>
            <Stack.Item>
              <Button.Checkbox
                checked={readyOnly}
                onClick={() => {
                  setReadyOnly(!readyOnly);
                  resetResults();
                }}
              >
                Craftable only
              </Button.Checkbox>
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow>
        <Stack fill>
          <Stack.Item width="14em">
            <Section fill scrollable title="Categories">
              <Tabs vertical>
                {['All', 'Pinned', ...categories].map((group) => {
                  const count = matches.filter((r) => inGroup(r, group)).length;
                  if (
                    !count &&
                    group !== category &&
                    group !== 'Pinned' &&
                    group !== 'All'
                  ) {
                    return null;
                  }
                  return (
                    <Tabs.Tab
                      key={group}
                      selected={category === group}
                      onClick={() => {
                        setCategory(group);
                        resetResults();
                      }}
                    >
                      {group === 'Pinned' && <Icon name="thumbtack" />} {group}{' '}
                      ({count})
                    </Tabs.Tab>
                  );
                })}
              </Tabs>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section
              fill
              scrollable
              ref={resultsPanel}
              onScroll={() => {
                const panel = resultsPanel.current;
                if (!panel || limit >= results.length) {
                  return;
                }
                // Render the next batch while there's still one screen left.
                if (
                  panel.scrollHeight - panel.scrollTop <=
                  panel.clientHeight * 2
                ) {
                  setLimit(limit + PAGE_SIZE);
                }
              }}
              title={category}
              buttons={busy ? <Box color="average">Crafting…</Box> : null}
            >
              {!results.length && (
                <Box color="label" p={1}>
                  {category === 'Pinned' && !pins.length
                    ? 'Pin a recipe with the thumbtack next to its name.'
                    : 'No matching recipes. Try another category or clear the filters.'}
                </Box>
              )}
              {results.slice(0, limit).map((recipe) => {
                const { id, variants } = recipe;
                const variant =
                  variants.find((v) => v.id === choices[id]) ??
                  variants.find((v) => available[v.id]) ??
                  variants.find((v) => blocked[v.id]) ??
                  variants[0];
                return (
                  <RecipeRow
                    key={variant.id}
                    recipe={recipe}
                    variant={variant}
                    onSelect={(value) =>
                      setChoices((prev) => ({ ...prev, [id]: value }))
                    }
                    pinned={pins.includes(id)}
                    togglePin={() =>
                      setPins(
                        pins.includes(id)
                          ? pins.filter((pin) => pin !== id)
                          : [...pins, id],
                      )
                    }
                  />
                );
              })}
            </Section>
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
}

function RecipeRow(props: {
  recipe: Recipe;
  variant: Variant;
  onSelect: (id: string) => void;
  pinned: boolean;
  togglePin: () => void;
}) {
  const { act, data } = useBackend<CraftingData>();
  const { recipe, variant, onSelect, pinned, togglePin } = props;
  const { title, category, variants } = recipe;
  const { id, time, ingredients, tool, skills, sprite } = variant;
  const image = data.icons[sprite];
  const blocked = data.blocked[id];
  const max = data.available[id] || 0;
  const [amount, setAmount] = useState(1);
  const quantity = Math.min(amount, max || 1);
  // Blocked recipes have all the parts but still need a tool, skill or location.
  const hasParts = !!max || !!blocked;
  return (
    <Box backgroundColor="rgba(255,255,255,0.04)" p={1} mb={0.5}>
      <Stack align="center">
        <Stack.Item>
          <Button
            icon="thumbtack"
            selected={pinned}
            color="transparent"
            aria-label={`${pinned ? 'Unpin' : 'Pin'} ${title}`}
            tooltip={pinned ? 'Unpin' : 'Pin recipe'}
            onClick={togglePin}
          />
        </Stack.Item>
        <Stack.Item>
          <Box
            width="44px"
            height="44px"
            backgroundColor="rgba(0,0,0,0.3)"
            style={{
              display: 'grid',
              placeItems: 'center',
              borderRadius: '3px',
            }}
          >
            {image && (
              <img
                alt={title}
                title={category}
                src={`data:image/png;base64,${image}`}
                width={32}
                height={32}
                style={{ objectFit: 'contain', imageRendering: 'pixelated' }}
              />
            )}
          </Box>
        </Stack.Item>
        <Stack.Item grow ml={0.5}>
          <Stack align="center">
            <Stack.Item grow>
              <Box bold color={max ? 'good' : 'white'}>
                {title}
                {time > 0 && (
                  <Box inline ml={1} color="label" fontSize="0.9em">
                    <Icon name="clock" /> {time}s base
                  </Box>
                )}
              </Box>
            </Stack.Item>
            {variants.length > 1 && (
              <Stack.Item minWidth="7.6em">
                <Dropdown
                  width="max-content"
                  menuWidth="max-content"
                  selected={id}
                  displayText={variant.material}
                  onSelected={onSelect}
                  options={[...variants]
                    .sort(
                      (a, b) =>
                        Number(!!data.available[b.id]) -
                          Number(!!data.available[a.id]) ||
                        Number(!!data.blocked[b.id]) -
                          Number(!!data.blocked[a.id]) ||
                        (a.material || '').localeCompare(b.material || ''),
                    )
                    .map((v) => ({
                      value: v.id,
                      displayText: (
                        <Box color={data.available[v.id] ? 'good' : undefined}>
                          {v.material}
                        </Box>
                      ),
                    }))}
                />
              </Stack.Item>
            )}
            <Stack.Item width="9em">
              <Button
                fluid
                lineHeight="1.833em"
                textAlign="center"
                icon={max ? 'hammer' : undefined}
                disabled={!max || !!data.busy}
                onClick={() => act('craft', { id, quantity })}
              >
                {max
                  ? `Craft ×${quantity * variant.yield}`
                  : blocked || 'Missing parts'}
              </Button>
            </Stack.Item>
          </Stack>
          <Stack align="start" mt={0.4}>
            <Stack.Item grow>
              <Box
                style={{
                  display: 'grid',
                  gridTemplateColumns: '5em 1fr',
                  gap: '0.2em 0.5em',
                }}
              >
                <Box color="label">Materials</Box>
                <Box color={hasParts ? 'good' : undefined}>
                  {hasParts && (
                    <span title="Materials in reach">
                      <Icon name="check" mr={0.5} />
                    </span>
                  )}
                  {ingredients}
                </Box>
                {!!tool && (
                  <>
                    <Box color="label">Tools</Box>
                    <Box
                      color={blocked === 'Missing tool' ? 'average' : undefined}
                    >
                      {tool}
                    </Box>
                  </>
                )}
                {!!skills && (
                  <>
                    <Box color="label">Skills</Box>
                    <Box
                      color={
                        blocked === 'Missing skill' ? 'average' : undefined
                      }
                    >
                      {skills}
                    </Box>
                  </>
                )}
              </Box>
            </Stack.Item>
            {max > 1 && (
              <Stack.Item width="9em">
                <Stack>
                  <Stack.Item grow>
                    <NumberInput
                      width="100%"
                      value={quantity}
                      minValue={1}
                      maxValue={max}
                      step={1}
                      onChange={setAmount}
                    />
                  </Stack.Item>
                  <Stack.Item>
                    <Button onClick={() => setAmount(max)}>Max</Button>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            )}
          </Stack>
        </Stack.Item>
      </Stack>
    </Box>
  );
}
