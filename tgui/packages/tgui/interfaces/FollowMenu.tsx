import {
  Box,
  Button,
  Collapsible,
  Icon,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend, useLocalState } from '../backend';
import { COLORS } from '../constants';
import { Window } from '../layouts';
import { departmentColor } from './common/departmentClass';
import { JOB2ICON } from './common/JobToIcon';
import { SearchBar } from './common/SearchBar';

export type FollowData = {
  ghosts: FollowTarget[];
  categories: string[];
  is_mod: BooleanLike;
};

type FollowStatus = 'living' | 'dead' | 'observers';

type FollowTarget = {
  name: string;
  ref: string;
  category: string;
  status: FollowStatus;
  has_ckey: BooleanLike;
  job: string;
  assigned_role: string | null;
  visible_role: string | null;
  special_character: number; // 0 (non-antag), 1 (special role) or 2 (antag)
};

const statusFilters: { status: FollowStatus; label: string; icon: string }[] = [
  { status: 'living', label: 'Living', icon: 'heart' },
  { status: 'dead', label: 'Dead', icon: 'skull' },
  { status: 'observers', label: 'Observers', icon: 'ghost' },
];

const categoryIcons: Record<string, string> = {
  Command: 'star',
  'Command Support': 'id-card',
  Security: 'shield-alt',
  Engineering: 'wrench',
  Medical: 'briefcase-medical',
  Science: 'flask',
  Operations: 'box',
  Service: 'utensils',
  Civilian: 'users',
  Equipment: 'robot',
  Miscellaneous: 'users',
  'Off-ship': 'space-shuttle',
  'Named Creatures': 'paw',
  'Other Characters': 'user',
  'Other Mobs': 'bug',
  Observers: 'ghost',
  Storytellers: 'book-open',
};

const jobIcons: Record<string, string> = JOB2ICON;

export const FollowMenu = () => {
  const { act, data } = useBackend<FollowData>();
  const [searchTerm, setSearchTerm] = useLocalState('searchTerm', '');
  const [hasCkeyOnly, setHasCkeyOnly] = useLocalState('hasCkeyOnly', false);
  const [visibleStatuses, setVisibleStatuses] = useLocalState<
    Record<FollowStatus, boolean>
  >('visibleStatuses', { living: true, dead: false, observers: false });
  const query = searchTerm.trim().toLowerCase();
  const matches = data.ghosts
    .filter(
      (target) =>
        (!hasCkeyOnly || Boolean(target.has_ckey)) &&
        `${target.name} ${target.job}`.toLowerCase().includes(query),
    )
    .sort((a, b) => a.name.localeCompare(b.name));
  const groups = data.categories
    .map((category) => ({
      category,
      targets: matches.filter(
        (target) =>
          visibleStatuses[target.status] && target.category === category,
      ),
    }))
    .filter((group) => group.targets.length > 0);

  return (
    <Window width={800} height={600}>
      <Window.Content scrollable className="FollowMenu">
        <Section title="Follow Menu">
          <Stack align="center" mb={1}>
            <Stack.Item grow>
              <SearchBar
                autoFocus
                placeholder="Search name or job"
                query={searchTerm}
                onSearch={setSearchTerm}
              />
            </Stack.Item>
            <Stack.Item>
              <Button icon="sync" onClick={() => act('refresh')}>
                Refresh
              </Button>
            </Stack.Item>
          </Stack>
          <Stack>
            {statusFilters.map((filter) => (
              <Stack.Item key={filter.status} grow>
                <Button.Checkbox
                  fluid
                  checked={visibleStatuses[filter.status]}
                  onClick={() =>
                    setVisibleStatuses({
                      ...visibleStatuses,
                      [filter.status]: !visibleStatuses[filter.status],
                    })
                  }
                >
                  <Icon name={filter.icon} mr={0.5} />
                  {filter.label} (
                  {
                    matches.filter((target) => target.status === filter.status)
                      .length
                  }
                  )
                </Button.Checkbox>
              </Stack.Item>
            ))}
            <Stack.Item>
              <Button.Checkbox
                checked={hasCkeyOnly}
                tooltip="Only show mobs with a ckey."
                onClick={() => setHasCkeyOnly(!hasCkeyOnly)}
              >
                Has ckey
              </Button.Checkbox>
            </Stack.Item>
          </Stack>
        </Section>
        {groups.length === 0 && (
          <Section>
            <Box>
              {Object.values(visibleStatuses).some(Boolean)
                ? 'No matching characters for the enabled filters.'
                : 'Enable a status filter to show characters.'}
            </Box>
          </Section>
        )}
        {groups.map(({ category, targets }) => {
          const departmentAccent = departmentColor(category);
          const color =
            category === 'Command'
              ? '#8dc9ff'
              : departmentAccent === COLORS.department.other
                ? '#cbd5df'
                : departmentAccent;
          const icon = categoryIcons[category] || 'users';
          const [red, green, blue] = color.match(/[a-f\d]{2}/gi)!.map((hex) => {
            const channel = parseInt(hex, 16) / 255;
            return channel <= 0.04045
              ? channel / 12.92
              : ((channel + 0.055) / 1.055) ** 2.4;
          });
          const luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue;
          const headerText = luminance > 0.179 ? '#000000' : '#ffffff';
          return (
            <Section
              key={category}
              fitted
              mb={0.5}
              className="FollowMenu__group"
              style={{ borderLeft: `2px solid ${color}` }}
            >
              <Box px={0.5} py={0.25}>
                <Collapsible
                  key={String(Boolean(query))}
                  className="FollowMenu__header"
                  style={{ backgroundColor: color, color: headerText }}
                  open={Boolean(query) || category !== 'Other Mobs'}
                  mb={0}
                  child_mt={0.5}
                  title={
                    <Box inline>
                      <Icon name={icon} mr={0.5} />
                      {category} · {targets.length}
                    </Box>
                  }
                >
                  {category === 'Other Mobs' && (
                    <Box mb={0.5}>
                      Mobs on your z-level or a connected living player&apos;s
                      z-level. Refresh to update.
                    </Box>
                  )}
                  <Box className="FollowMenu__targets">
                    {targets.map((target) => {
                      // Ghosts can retain their body's job; keep their ghost icon.
                      const useCategoryIcon =
                        target.status === 'observers' ||
                        category === 'Named Creatures' ||
                        category === 'Other Mobs';
                      const targetIcon = useCategoryIcon
                        ? icon
                        : jobIcons[target.job] ||
                          jobIcons[target.assigned_role || ''] ||
                          icon;
                      const role =
                        target.visible_role ||
                        (data.is_mod && target.special_character > 0
                          ? target.special_character === 2
                            ? 'Antagonist'
                            : 'Special role'
                          : '');
                      return (
                        <Button
                          key={target.ref}
                          className="FollowMenu__target"
                          tooltip={`Follow ${target.name}${target.job ? ` - ${target.job}` : ''}${target.status === 'dead' ? ' (Dead)' : ''}${role ? ` (${role})` : ''}`}
                          onClick={() =>
                            act('follow_target', { follow_target: target.ref })
                          }
                        >
                          <Icon name={targetIcon} color={color} mr={0.5} />
                          {target.name}
                          {target.status === 'dead' && (
                            <Icon name="skull" color="#f1f3f5" ml={0.5} />
                          )}
                          {role && (
                            <Icon
                              name="exclamation-circle"
                              color="#ff9898"
                              ml={0.5}
                            />
                          )}
                        </Button>
                      );
                    })}
                  </Box>
                </Collapsible>
              </Box>
            </Section>
          );
        })}
      </Window.Content>
    </Window>
  );
};
