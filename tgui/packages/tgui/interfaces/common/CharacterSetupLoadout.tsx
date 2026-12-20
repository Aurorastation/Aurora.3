import { useMemo } from 'react';
import { Box, Button, Image, Input, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useLocalState } from '../../backend';

/** A gear of the static loadout catalog, see `/datum/gear/proc/get_ui_catalog_data` */
type LoadoutGear = {
  name: string;
  cost: number;
  description: string;
  /** Tag group -> tags */
  tags: Record<string, string[]>;
  icon?: string;
  /** Names of the item variants that can be chosen */
  options?: string[];
  // Restrictions, only present when set
  faction?: string;
  roles?: string[];
  species?: string[];
  cultures?: string[];
  culture_names?: string[];
  origins?: string[];
  origin_names?: string[];
  religions?: string[];
  citizenships?: string[];
};

type LoadoutTagGroupData = {
  name: string;
  tags: string[];
  /** The character property the tags are compared to, if any */
  restriction:
    | 'faction'
    | 'role'
    | 'department'
    | 'species'
    | 'origin'
    | 'culture'
    | null;
};

export type LoadoutCatalog = {
  tag_groups: LoadoutTagGroupData[];
  /** The "No ... Restriction" tags, which are never irrelevant */
  unrestricted_tags: string[];
  gear: LoadoutGear[];
};

type LoadoutCharacter = {
  faction: string | null;
  job: string | null;
  departments: string[];
  species: string | null;
  culture: string | null;
  culture_name: string | null;
  origin: string | null;
  origin_name: string | null;
  religion: string | null;
  citizenship: string | null;
  whitelisted_species: string[];
};

type LoadoutTweak = {
  label: string;
  preview_color?: string | null;
  checkbox?: BooleanLike;
  checked?: BooleanLike;
  topic: Record<string, string | number>;
};

type LoadoutChosenGear = {
  name: string;
  icon_image?: string | null;
  tweaks: LoadoutTweak[];
};

export type LoadoutPreferenceItem = {
  kind: 'loadout';
  name: string;
  ref: string;
  slot: number;
  cost: number;
  cost_limit: number;
  gear_reset: boolean | number;
  catalog_ready: boolean | number;
  character: LoadoutCharacter;
  chosen: LoadoutChosenGear[];
};

type LoadoutTag = {
  name: string;
  count: number;
  /** No gear would be shown if this tag was selected */
  empty: boolean;
  has_selected: boolean;
  /** Makes no sense for the character, eg. a tag of another faction */
  irrelevant: boolean;
  selected: boolean;
};

type LoadoutSort = 'name' | 'cost' | 'chosen';

const sortLabels: Record<LoadoutSort, string> = {
  name: 'Name',
  cost: 'Cost',
  chosen: 'Chosen first',
};

/** Factions whose characters can take the gear of every faction, see `/datum/gear/proc/check_faction` */
const isFactionUnrestricted = (faction: string | null) =>
  !faction ||
  faction === 'None' ||
  faction === 'Stellar Corporate Conglomerate';

const listOrEmpty = <T,>(list: T[] | undefined | null): T[] =>
  Array.isArray(list) ? list : [];

const shortList = (list: string[], max = 4) =>
  list.length > max
    ? `${list.slice(0, max).join(', ')} and ${list.length - max} more`
    : list.join(', ');

/**
 * Why the character can't take the gear, empty if they can.
 * Mirrors `/datum/gear/proc/check_*`. The role is not checked while no job is chosen.
 */
const getRestrictionFailures = (
  gear: LoadoutGear,
  character: LoadoutCharacter,
): string[] => {
  const failures: string[] = [];
  if (
    gear.faction &&
    !isFactionUnrestricted(character.faction) &&
    gear.faction !== character.faction
  ) {
    failures.push(`faction ${gear.faction}`);
  }
  if (character.job && gear.roles && !gear.roles.includes(character.job)) {
    failures.push(`role ${shortList(gear.roles)}`);
  }
  if (gear.species?.length && !gear.species.includes(character.species || '')) {
    failures.push(`species ${shortList(gear.species)}`);
  }
  if (
    character.culture &&
    gear.cultures &&
    !gear.cultures.includes(character.culture)
  ) {
    failures.push(`culture ${shortList(listOrEmpty(gear.culture_names))}`);
  }
  if (
    character.origin &&
    gear.origins &&
    !gear.origins.includes(character.origin)
  ) {
    failures.push(`origin ${shortList(listOrEmpty(gear.origin_names))}`);
  }
  if (
    character.religion &&
    gear.religions &&
    !gear.religions.includes(character.religion)
  ) {
    failures.push(`religion ${shortList(gear.religions)}`);
  }
  if (
    character.citizenship &&
    gear.citizenships &&
    !gear.citizenships.includes(character.citizenship)
  ) {
    failures.push(`citizenship ${shortList(gear.citizenships)}`);
  }
  return failures;
};

/** All restrictions of the gear, shown with "More info" */
const getRestrictionInfo = (gear: LoadoutGear): string[] => {
  const info: string[] = [];
  if (gear.faction) {
    info.push(`Faction: ${gear.faction}`);
  }
  if (gear.roles) {
    info.push(`Role: ${gear.roles.join(', ')}`);
  }
  if (gear.cultures) {
    info.push(`Culture: ${listOrEmpty(gear.culture_names).join(', ')}`);
  }
  if (gear.origins) {
    info.push(`Origin: ${listOrEmpty(gear.origin_names).join(', ')}`);
  }
  if (gear.species) {
    info.push(`Valid species: ${gear.species.join(', ')}`);
  }
  if (gear.religions) {
    info.push(`Religion: ${gear.religions.join(', ')}`);
  }
  if (gear.citizenships) {
    info.push(`Citizenship: ${gear.citizenships.join(', ')}`);
  }
  return info;
};

/** Gear of species the player isn't whitelisted for is never shown, see `valid_gear_choices()` */
const isHiddenByWhitelist = (
  gear: LoadoutGear,
  character: LoadoutCharacter,
) => {
  const whitelisted = listOrEmpty(character.whitelisted_species);
  return (
    !!gear.species &&
    !!whitelisted.length &&
    !gear.species.some((species) => whitelisted.includes(species))
  );
};

const isTagIrrelevant = (
  group: LoadoutTagGroupData,
  tag: string,
  character: LoadoutCharacter,
  unrestrictedTags: string[],
) => {
  if (unrestrictedTags.includes(tag)) {
    return false;
  }
  switch (group.restriction) {
    case 'origin':
      return !!character.origin_name && tag !== character.origin_name;
    case 'culture':
      return !!character.culture_name && tag !== character.culture_name;
    case 'faction':
      return (
        !isFactionUnrestricted(character.faction) && tag !== character.faction
      );
    case 'role':
      return !!character.job && tag !== character.job;
    case 'department':
      return (
        !!character.job && !listOrEmpty(character.departments).includes(tag)
      );
    case 'species':
      return tag !== character.species;
    default:
      return false;
  }
};

const getGearTags = (gear: LoadoutGear, group: string): string[] =>
  listOrEmpty(gear.tags?.[group]);

const getLoadoutTagTooltip = (tag: LoadoutTag) => {
  const parts: string[] = [];
  const items = `${tag.count} ${tag.count === 1 ? 'item' : 'items'}`;

  if (tag.selected) {
    parts.push(
      `Selected: showing items with this tag (and any other selected tags or search), ${items}. Click to deselect.`,
    );
  } else if (tag.count > 0) {
    parts.push(
      `${items} you can pick with this tag (and any other selected tags or search). Click to select.`,
    );
  } else {
    parts.push(
      'No items you can pick have this tag together with the currently selected tags and search.',
    );
  }
  if (tag.has_selected) {
    parts.push('You have already chosen some items with this tag.');
  }
  if (tag.irrelevant) {
    parts.push("This tag doesn't apply to your character.");
  }
  return (
    <>
      {parts.map((part, index) => (
        <Box key={part} mt={index > 0 ? 0.5 : 0}>
          {part}
        </Box>
      ))}
    </>
  );
};

const LoadoutTagGroupRow = (props: {
  name: string;
  tags: LoadoutTag[];
  onToggle: (tag: string) => void;
}) => {
  const { name, tags, onToggle } = props;

  return (
    <Box className="loadout-tag-group">
      <Box className="loadout-tag-group__title">{name}</Box>
      <Box className="loadout-tag-group__tags">
        {tags.map((tag) => (
          <Button
            className={`loadout-tag${tag.irrelevant ? ' loadout-tag--irrelevant' : tag.empty ? ' loadout-tag--empty' : ''}${tag.selected ? ' loadout-tag--selected' : ''}`}
            color={tag.has_selected ? 'average' : undefined}
            compact
            key={tag.name}
            onClick={() => onToggle(tag.name)}
            selected={tag.selected}
            tooltip={getLoadoutTagTooltip(tag)}
          >
            {tag.name} ({tag.count})
          </Button>
        ))}
      </Box>
    </Box>
  );
};

/** Lowercase text searched for each gear: its name, description and variant names */
const buildSearchIndex = (catalog: LoadoutCatalog | undefined) => {
  const index = new Map<string, string>();
  for (const gear of listOrEmpty(catalog?.gear)) {
    index.set(
      gear.name,
      [gear.name, gear.description || '', ...listOrEmpty(gear.options)]
        .join('\n')
        .toLowerCase(),
    );
  }
  return index;
};

/** Variants of the gear that match a search term which its own name doesn't */
const getMatchedOptions = (gear: LoadoutGear, terms: string[]) => {
  const name = gear.name.toLowerCase();
  const missingTerms = terms.filter((term) => !name.includes(term));
  if (!missingTerms.length) {
    return [];
  }
  return listOrEmpty(gear.options).filter((option) => {
    const lowered = option.toLowerCase();
    return missingTerms.some((term) => lowered.includes(term));
  });
};

export const CharacterSetupLoadout = (props: {
  item: LoadoutPreferenceItem;
  catalog: LoadoutCatalog | undefined;
  sendTopic: (topic: Record<string, string | number>) => void;
}) => {
  const { item, catalog, sendTopic } = props;
  const character = item.character;
  const sendAction = (action: string, value: string | number = 1) =>
    sendTopic({ [action]: value });

  // Kept in the local store, so the filters survive switching tabs
  const [selectedTags, setSelectedTags] = useLocalState<Record<string, string>>(
    'loadout_selected_tags',
    {},
  );
  const [search, setSearch] = useLocalState('loadout_search', '');
  const [chosenOnly, setChosenOnly] = useLocalState(
    'loadout_chosen_only',
    false,
  );
  const [showAllItems, setShowAllItems] = useLocalState(
    'loadout_show_all_items',
    false,
  );
  const [showItemInfo, setShowItemInfo] = useLocalState(
    'loadout_show_item_info',
    false,
  );
  const [showHiddenTags, setShowHiddenTags] = useLocalState(
    'loadout_show_hidden_tags',
    false,
  );
  const [sort, setSort] = useLocalState<LoadoutSort>('loadout_sort', 'name');

  const searchIndex = useMemo(() => buildSearchIndex(catalog), [catalog]);

  const chosenByName = new Map(item.chosen.map((gear) => [gear.name, gear]));
  const remainingPoints = item.cost_limit - item.cost;
  const searchTerms = search.toLowerCase().split(/\s+/).filter(Boolean);
  const searching = !!searchTerms.length;
  const filtering = Object.keys(selectedTags).length > 0;
  const tagGroups = listOrEmpty(catalog?.tag_groups);
  const unrestrictedTags = listOrEmpty(catalog?.unrestricted_tags);

  // For every tag, count the gear that would be shown if that tag was selected, given the search and the tags selected in other groups.
  const tagCounts: Record<string, Record<string, number>> = {};
  const chosenTags: Record<string, Set<string>> = {};
  const visible: LoadoutGear[] = [];
  const failuresByName = new Map<string, string[]>();
  for (const gear of listOrEmpty(catalog?.gear)) {
    const chosen = chosenByName.has(gear.name);
    if (chosen) {
      for (const group of Object.keys(gear.tags || {})) {
        chosenTags[group] ??= new Set();
        for (const tag of getGearTags(gear, group)) {
          chosenTags[group].add(tag);
        }
      }
    }
    if (isHiddenByWhitelist(gear, character)) {
      continue;
    }
    const failures = getRestrictionFailures(gear, character);
    failuresByName.set(gear.name, failures);
    if (!showAllItems && !chosen && failures.length) {
      continue;
    }
    if (chosenOnly) {
      if (chosen) {
        visible.push(gear);
      }
    }
    if (searching) {
      const haystack = searchIndex.get(gear.name) || '';
      if (!searchTerms.every((term) => haystack.includes(term))) {
        continue;
      }
    }
    const failedGroups = Object.keys(selectedTags).filter(
      (group) => !getGearTags(gear, group).includes(selectedTags[group]),
    );
    if (failedGroups.length > 1) {
      continue;
    }
    if (
      !chosenOnly &&
      !failedGroups.length &&
      (filtering || searching || chosen)
    ) {
      visible.push(gear);
    }
    for (const group of Object.keys(gear.tags || {})) {
      if (failedGroups.length && failedGroups[0] !== group) {
        continue;
      }
      tagCounts[group] ??= {};
      for (const tag of getGearTags(gear, group)) {
        tagCounts[group][tag] = (tagCounts[group][tag] || 0) + 1;
      }
    }
  }

  const sortedVisible = [...visible];
  if (sort === 'cost') {
    sortedVisible.sort((a, b) => b.cost - a.cost);
  } else if (sort === 'chosen') {
    sortedVisible.sort(
      (a, b) =>
        Number(chosenByName.has(b.name)) - Number(chosenByName.has(a.name)),
    );
  }

  const toggleTag = (group: string, tag: string) => {
    const next = { ...selectedTags };
    if (next[group] === tag) {
      delete next[group];
    } else {
      // Tags of the same group are mutually exclusive
      next[group] = tag;
    }
    setSelectedTags(next);
    setChosenOnly(false);
  };

  const updateSearch = (value: string) => {
    setSearch(value);
    if (value) {
      setChosenOnly(false);
    }
  };

  let summary: string;
  if (chosenOnly) {
    summary = `Showing your ${visible.length} chosen items. Tags and search are kept, click the button again to go back to them.`;
  } else if (!filtering && !searching) {
    summary =
      'Showing your chosen items. Select tags or search to browse all items.';
  } else {
    summary = `${visible.length} ${visible.length === 1 ? 'item matches' : 'items match'}.`;
  }

  return (
    <Box className="loadout-preferences">
      {item.gear_reset ? (
        <Box color="bad" mb={1} textAlign="center">
          Your loadout failed to load and will be reset if you save this slot.
        </Box>
      ) : null}
      <Stack align="center" justify="center">
        <Stack.Item>
          <Button icon="chevron-left" onClick={() => sendAction('prev_slot')} />
        </Stack.Item>
        <Stack.Item>
          <Box bold>
            Slot {item.slot} &middot; {item.cost}/{item.cost_limit} points
          </Box>
        </Stack.Item>
        <Stack.Item>
          <Button
            icon="chevron-right"
            onClick={() => sendAction('next_slot')}
          />
        </Stack.Item>
        <Stack.Item>
          <Button icon="clone" onClick={() => sendAction('duplicate_loadout')}>
            Duplicate Loadout
          </Button>
        </Stack.Item>
        <Stack.Item>
          <Button
            color="bad"
            icon="trash"
            onClick={() => sendAction('clear_loadout')}
          >
            Clear Loadout
          </Button>
        </Stack.Item>
      </Stack>
      {!catalog ? (
        <Box color="label" my={2} textAlign="center">
          {item.catalog_ready
            ? 'Loading the item catalog...'
            : 'The item catalog is not ready yet, please try again in a moment.'}
        </Box>
      ) : (
        <Box className="loadout-tag-groups">
          {tagGroups.map((group) => {
            const tags: LoadoutTag[] = [];
            for (const tagName of group.tags) {
              const selected = selectedTags[group.name] === tagName;
              const irrelevant = isTagIrrelevant(
                group,
                tagName,
                character,
                unrestrictedTags,
              );
              if (irrelevant && !showHiddenTags && !selected) {
                continue;
              }
              const count = tagCounts[group.name]?.[tagName] || 0;
              tags.push({
                name: tagName,
                count,
                selected,
                has_selected:
                  !unrestrictedTags.includes(tagName) &&
                  !!chosenTags[group.name]?.has(tagName),
                empty: !count && !selected,
                irrelevant,
              });
            }
            if (!tags.length) {
              return null;
            }
            return (
              <LoadoutTagGroupRow
                key={group.name}
                name={group.name}
                tags={tags}
                onToggle={(tag) => toggleTag(group.name, tag)}
              />
            );
          })}
          <Stack justify="center" wrap>
            <Stack.Item>
              <Button
                disabled={!filtering}
                icon="filter-circle-xmark"
                onClick={() => setSelectedTags({})}
                tooltip="Deselect all tags"
              >
                Clear tags
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="list-check"
                onClick={() => setChosenOnly(!chosenOnly)}
                selected={chosenOnly}
                tooltip="Show only the items you have chosen, without losing the selected tags and search"
              >
                Show chosen items ({item.chosen.length})
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon={showItemInfo ? 'eye-slash' : 'eye'}
                onClick={() => setShowItemInfo(!showItemInfo)}
                tooltip="Restrictions and tags of the items"
              >
                {showItemInfo ? 'Less info...' : 'More info...'}
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon={showAllItems ? 'eye-slash' : 'eye'}
                onClick={() => setShowAllItems(!showAllItems)}
                tooltip="Items that your character cannot take, eg. of other factions or roles"
              >
                {showAllItems ? 'Fewer items...' : 'More items...'}
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon={showHiddenTags ? 'eye-slash' : 'eye'}
                onClick={() => setShowHiddenTags(!showHiddenTags)}
                tooltip="Tags that make no sense for your character, eg. of other factions"
              >
                {showHiddenTags ? 'Fewer tags...' : 'More tags...'}
              </Button>
            </Stack.Item>
          </Stack>
        </Box>
      )}
      <Stack align="center">
        <Stack.Item grow>
          <Input
            expensive={150}
            fluid
            onChange={updateSearch}
            onDragStart={(event) => event.stopPropagation()}
            onEscape={() => updateSearch('')}
            onMouseDown={(event) => event.stopPropagation()}
            placeholder="Search all items by name, description or variant (eg. passport)"
            value={search}
          />
        </Stack.Item>
        {!!search && (
          <Stack.Item>
            <Button
              icon="xmark"
              onClick={() => updateSearch('')}
              tooltip="Clear the search"
            />
          </Stack.Item>
        )}
        <Stack.Item>
          <Box color="label">Sort:</Box>
        </Stack.Item>
        {(Object.keys(sortLabels) as LoadoutSort[]).map((sortKey) => (
          <Stack.Item key={sortKey}>
            <Button
              onClick={() => setSort(sortKey)}
              selected={sort === sortKey}
            >
              {sortLabels[sortKey]}
            </Button>
          </Stack.Item>
        ))}
      </Stack>
      <Box color="label" mt={0.5}>
        {summary}
      </Box>
      <Box className="loadout-items">
        {sortedVisible.map((gear) => {
          const chosenGear = chosenByName.get(gear.name);
          const chosen = !!chosenGear;
          const failures = failuresByName.get(gear.name) || [];
          const available = !failures.length;
          const unaffordable = !chosen && gear.cost > remainingPoints;
          const matchedOptions = searching
            ? getMatchedOptions(gear, searchTerms)
            : [];
          const restrictionInfo = showItemInfo ? getRestrictionInfo(gear) : [];
          const allTags = showItemInfo
            ? Object.keys(gear.tags || {}).flatMap((group) =>
                getGearTags(gear, group),
              )
            : [];
          return (
            <Box
              className={`loadout-item${chosen ? ' loadout-item--selected' : ''}${!available ? ' loadout-item--unavailable' : ''}${unaffordable ? ' loadout-item--unaffordable' : ''}`}
              key={gear.name}
            >
              <Stack align="center">
                {!!(chosenGear?.icon_image || gear.icon) && (
                  <Stack.Item>
                    {chosenGear?.icon_image ? (
                      <Image
                        height="32px"
                        src={`data:image/png;base64,${chosenGear.icon_image}`}
                        style={{ imageRendering: 'pixelated' }}
                        width="32px"
                      />
                    ) : (
                      <Box className={gear.icon} />
                    )}
                  </Stack.Item>
                )}
                <Stack.Item grow>
                  <Button
                    color={chosen ? 'average' : 'transparent'}
                    disabled={unaffordable}
                    fluid
                    onClick={() => sendAction('toggle_gear', gear.name)}
                    selected={chosen}
                    tooltip={
                      unaffordable
                        ? `Not enough points: costs ${gear.cost}, you have ${remainingPoints} left.`
                        : undefined
                    }
                  >
                    {gear.name}
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Box bold color={unaffordable ? 'bad' : undefined}>
                    {gear.cost} pt
                  </Box>
                </Stack.Item>
              </Stack>
              <Box color="label" mt={0.5}>
                {gear.description}
              </Box>
              {!available && (
                <Box color="bad" fontSize={0.85} mt={0.5}>
                  Your character can't take this, it requires{' '}
                  {failures.join('; ')}.
                </Box>
              )}
              {unaffordable && (
                <Box color="bad" fontSize={0.85} mt={0.5}>
                  Not enough points: costs {gear.cost}, you have{' '}
                  {remainingPoints} left.
                </Box>
              )}
              {!!matchedOptions.length && (
                <Box color="good" fontSize={0.85} mt={0.5}>
                  Matching variants: {shortList(matchedOptions, 6)}
                </Box>
              )}
              {!!restrictionInfo.length && (
                <Box fontSize={0.85} mt={0.5}>
                  {restrictionInfo.join(' · ')}
                </Box>
              )}
              {!!allTags.length && (
                <Box color="label" fontSize={0.85} mt={0.5}>
                  Tags: {allTags.join(' · ')}
                </Box>
              )}
              {!!chosenGear?.tweaks.length && (
                <Box className="loadout-item__tweaks" mt={0.5}>
                  {chosenGear.tweaks.map((tweak) =>
                    tweak.checkbox ? (
                      <Button.Checkbox
                        checked={!!tweak.checked}
                        compact
                        fluid
                        key={tweak.label + tweak.topic.tweak}
                        onClick={() => sendTopic(tweak.topic)}
                      >
                        {tweak.label}
                      </Button.Checkbox>
                    ) : (
                      <Button
                        compact
                        fluid
                        key={tweak.label + tweak.topic.tweak}
                        onClick={() => sendTopic(tweak.topic)}
                      >
                        {!!tweak.preview_color && (
                          <Box
                            className="preference-action__color"
                            style={{ backgroundColor: tweak.preview_color }}
                          />
                        )}
                        {tweak.label}
                      </Button>
                    ),
                  )}
                </Box>
              )}
            </Box>
          );
        })}
      </Box>
    </Box>
  );
};
