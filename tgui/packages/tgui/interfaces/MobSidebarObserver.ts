type ObserverKey = [section: string, label: string, icon: string];

// The name used to dispatch each command stays on the original verb entry.
const ghostCommands: Record<string, ObserverKey> = {
  Teleport: ['Navigation', 'Jump to area', 'map-location-dot'],
  Follow: ['Navigation', 'Follow', 'crosshairs'],
  'Jump to Mob': ['Navigation', 'Jump to mob', 'location-arrow'],
  'Re-enter Corpse': ['Navigation', 'Return to body', 'right-to-bracket'],
  'Show Crew Manifest': ['Observation', 'Crew manifest', 'address-book'],
  'Analyze Air': ['Observation', 'Analyze air', 'wind'],
  'Medical Scan Target': ['Observation', 'Scan target', 'stethoscope'],
  'Toggle Darkness': ['Observation', 'Night vision', 'moon'],
  'Toggle Ghost Vision': ['Observation', 'See ghosts', 'ghost'],
  'Toggle MedicHUD': ['Observation', 'Medical HUD', 'heart-pulse'],
  'Toggle AntagHUD': ['Observation', 'Antag HUD', 'user-secret'],
  'Toggle Inquisitiveness': ['Observation', 'Click to examine', 'magnifying-glass'],
  'Ghost Spawner': ['Ghost roles', 'Browse roles', 'people-group'],
  'Submit pAI personality': ['Ghost roles', 'Offer pAI', 'microchip'],
  'Revoke pAI personality': ['Ghost roles', 'Withdraw pAI', 'xmark'],
};

const staffCommands: Record<string, ObserverKey> = {
  'View Tickets': ['Staff desk', 'Tickets', 'ticket'],
  'Player Panel': ['Staff desk', 'Players', 'users'],
  'Admin PM': ['Staff desk', 'Message player', 'comment'],
  'Player Notes': ['Staff desk', 'Player notes', 'book'],
};

export function observerPresentation(name: string, category: string, role: string) {
  if (category === 'Ghost') return ghostCommands[name];
  if (role === 'Admin observer' && (category === 'Admin' || category.startsWith('Admin.'))) {
    return staffCommands[name];
  }
}
