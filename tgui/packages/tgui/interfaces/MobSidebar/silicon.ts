// Keep the native control or verb available to the caller for activation.
// These labels are the compact text shown on the sidebar keys.
type Key = [section: string, label: string, icon?: string];
type Entry = { group: string; name: string; ref?: string; value?: string };

const cameraControls: Record<string, Key> = {
  'AI Core': ['Cameras', 'Core view', 'microchip'],
  'Show Camera List': ['Cameras', 'Camera list', 'video'],
  'Track With Camera': ['Cameras', 'Track crew', 'crosshairs'],
  'Toggle Camera Light': ['Cameras', 'Light', 'lightbulb'],
  'Move Up': ['Cameras', 'Deck up', 'arrow-up'],
  'Move Down': ['Cameras', 'Deck down', 'arrow-down'],
  'Take Image': ['Imaging', 'Photo mode', 'camera'],
  'View Images': ['Imaging', 'Album', 'images'],
  'Set Sensor Augmentation': ['Imaging', 'Sensors', 'eye'],
  'Remote Control Shell': ['Station systems', 'Use shell', 'robot'],
  'Show Crew Manifest': ['Station systems', 'Manifest', 'users'],
  Announcement: ['Station systems', 'Announce', 'bullhorn'],
  'State Laws': ['Station systems', 'Law manager', 'list'],
  'Call Evacuation': ['Emergency', 'Call evacuation', 'shuttle-space'],
  'internal computing device': ['Station systems', 'Computer', 'desktop'],
};

const aiCommands: Record<string, Key> = {
  'Jump To Network': ['Cameras', 'Networks', 'network-wired'],
  'Radio Settings': ['Station systems', 'Radio', 'tower-broadcast'],
  'Cancel Evacuation': ['Emergency', 'Cancel evacuation', 'ban'],
  'Send Emergency Message': ['Emergency', 'Emergency message', 'envelope'],
};

const personalAi: Record<string, Key> = {
  'Open Computer Interface': ['Chassis', 'Software', 'microchip'],
  'Access Local Computer': ['Chassis', 'Host terminal', 'desktop'],
  'Unfold Chassis': ['Chassis', 'Unfold', 'expand'],
  'Collapse Chassis': ['Chassis', 'Fold', 'compress'],
  'Check location': ['Chassis', 'Locate card', 'location-dot'],
  'Choose Chassis': ['Appearance', 'Chassis', 'robot'],
  'Select card icon': ['Appearance', 'Card display', 'portrait'],
  'Choose Speech Verbs': ['Appearance', 'Speech style', 'comment'],
  'Cancel Camera View': ['Chassis', 'Reset view', 'eye'],
};

const robotControls: Record<string, Key> = {
  inventory: ['Field tools', 'Tool rack', 'toolbox'],
  store: ['Field tools', 'Stow tool', 'box-archive'],
  module: ['Field tools', 'Module', 'cubes'],
  panel: ['Field tools', 'Loadout', 'clipboard-list'],
  act_intent: ['Controls', 'Intent'],
  'damage zone': ['Controls', 'Aim'],
  'up hint': ['Controls', 'Look up', 'arrow-up'],
  pull: ['Controls', 'Release', 'link-slash'],
  'Return-to-core': ['Robot systems', 'Return to core', 'microchip'],
  radio: ['Robot systems', 'Radio', 'tower-broadcast'],
  'internal computing device': ['Robot systems', 'Computer', 'desktop'],
  health: ['Robot systems', 'Integrity'],
};

const robotCommands: Record<string, Key> = {
  'Toggle Lights': ['Controls', 'Lights', 'lightbulb'],
  'Self Diagnosis': ['Robot systems', 'Diagnostics', 'stethoscope'],
  'Toggle Component': ['Robot systems', 'Components', 'microchip'],
  'Set Sensor Augmentation': ['Robot systems', 'Sensors', 'eye'],
  'Set Mail Tag': ['Field tools', 'Mail tag', 'tag'],
  'View Matrix Info': ['Drone matrix', 'Matrix status', 'network-wired'],
  'View Own Matrix Upgrades': ['Drone matrix', 'My upgrades', 'list'],
  'Select Matrix Upgrades': ['Drone matrix', 'Set upgrades', 'screwdriver-wrench'],
};

export const siliconSections = [
  'Cameras', 'Imaging', 'Station systems', 'Emergency', 'Chassis', 'Appearance',
  'Module slots', 'Field tools', 'Modules', 'Robot systems', 'Drone matrix',
];

export const siliconSecondarySections = new Set(['Emergency', 'Appearance', 'Robot systems', 'Drone matrix']);

export function siliconPresentation(entry: Entry, role: string): Key | undefined {
  if (role === 'Station AI') {
    if (entry.group === 'Controls') return cameraControls[entry.name] ?? ['Station systems', entry.name];
    if (!entry.ref && entry.group === 'AI Commands') return aiCommands[entry.name];
  }
  if (role === 'Personal AI' && !entry.ref) return personalAi[entry.name];
  if (role === 'Cyborg' || role === 'Maintenance drone') {
    if (entry.group === 'Controls') return robotControls[entry.name];
    if (!entry.ref) return robotCommands[entry.name];
  }
}
