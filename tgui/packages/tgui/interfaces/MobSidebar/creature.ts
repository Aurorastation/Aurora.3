type Key = [section: string, label: string, icon?: string];

const nativeControls: Record<string, Key> = {
  // The diagram itself handles clicks on individual body parts.
  'damage zone': ['Controls', 'Aim at'],
  mov_intent: ['Movement', 'Pace', 'person-walking'],
  pull: ['Controls', 'Stop pulling', 'link-slash'],
  resist: ['Controls', 'Resist', 'person-burst'],
  purged: ['Controls', 'Purge status'],
  chemicals: ['Host', 'Chemical reserve', 'flask'],
};

const movement: Record<string, Key> = {
  Rest: ['Movement', 'Rest', 'bed'],
  'Move Upwards': ['Movement', 'Climb up', 'angles-up'],
  'Move Downwards': ['Movement', 'Climb down', 'angles-down'],
  'Look Up': ['Movement', 'Look up', 'arrow-up'],
  'Look Down': ['Movement', 'Look down', 'arrow-down'],
  'Face Direction': ['Movement', 'Turn', 'compass'],
  'Adjust walk speed': ['Movement', 'Walk speed', 'gauge'],
  'Prepare To Maneuver': ['Movement', 'Maneuver', 'person-running'],
};

// Only specialize verbs present on this creature. Spells and module actions
// retain their native sprites even when they happen to share a display name.
const abilities: Record<string, Key> = {
  'Make Sound': ['Abilities', 'Make sound', 'volume-high'],
  'Toggle Darkvision': ['Abilities', 'Darkvision', 'moon'],
  'Toggle Burrowing': ['Abilities', 'Burrow', 'person-digging'],
  'Pick up item': ['Abilities', 'Pick up item', 'hand'],
  'Drop held item': ['Abilities', 'Drop item', 'hand-holding'],
  'Radio Settings': ['Abilities', 'Radio', 'broadcast-tower'],
  Infest: ['Host', 'Infest', 'bug'],
  'Exit Host': ['Host', 'Leave host', 'right-from-bracket'],
  'Assume Control': ['Host', 'Take control', 'brain'],
  'Release Control': ['Host', 'Release control', 'hand-peace'],
  'Inspect Host Health': ['Host', 'Examine host', 'stethoscope'],
  'Revive Host': ['Host', 'Revive host', 'heart-pulse'],
  'Torment host': ['Host', 'Torment host', 'bolt'],
  'Devour Brain': ['Host', 'Devour brain', 'skull'],
};

export function creatureKey(entry: { name: string; group: string; ref?: string }): Key | undefined {
  if (entry.group === 'Host' && entry.name === 'health') return ['Host', 'Host health'];
  if (entry.group === 'Controls') return nativeControls[entry.name];
  if (entry.ref) return undefined;
  if (entry.group === 'IC.Maneuver') return movement[entry.name];
  if (entry.group === 'Abilities') return abilities[entry.name] ?? movement[entry.name];
}
