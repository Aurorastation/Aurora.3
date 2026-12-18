/**
 * Various focus helpers.
 *
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

/**
 * Moves focus to the BYOND map window.
 */
export const focusMap = () => {
  Byond.winset('mapwindow.map', {
    focus: true,
  });
};

/**
 * Moves focus to the browser window.
 */
export const focusWindow = () => {
  Byond.winset(Byond.windowId, {
    focus: true,
  });
};

/** Show a new or resumed window. Inventory must leave movement on the map. */
export function showWindow(name: string) {
  if (name === 'ItemStorage' || name === 'EquipmentMenu') {
    Byond.winset(null, {
      [Byond.windowId + '.is-visible']: true,
      [Byond.windowId + '.focus']: true,
      'mapwindow.map.focus': true,
    });
  } else {
    Byond.winset(Byond.windowId, { 'is-visible': true });
  }
}
