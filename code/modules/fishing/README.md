# Fishing

## Getting started

Order a fishing kit from Recreation in Cargo, or make a wooden rod from four wooden planks. The fishing spots on Moghes and Ouerea also have rods. Both rods come with a line and hook.

1. Use a slice of bread, cheese wedge, dough, raw cutlet, fish fillet or raw shrimp on the rod. Use tackle in the same way to swap parts. Right-click the active rod to remove a part.
2. Examine water to see its fish. Click a clear spot within seven tiles, then click again when the float dips. The strongest tug gives a head start.
3. Hold left click to raise the green bar. Keep the fish inside it until the meter fills. A minnow lure lets you hold right click to lower the bar and release to hover.
4. Throw a catch back into its native water or put it on a table and use a sharp tool to cut fillets.

Using the rod in hand cancels a cast. When idle, the same action toggles automatic reeling. Prized fish require manual reeling. Holodeck water is for practice and produces no food.

## Other equipment

On help intent, click adjacent natural water with a spear to try spearfishing. A spear with an explosive attached cannot fish.

Click adjacent natural water with a fishing cage to deploy it, then add bait. After 90 seconds, click with an empty hand to take the catch. Click the empty cage again to lift it. Lifting it early returns the unused bait.

## Source and attribution

Adapted from [Azure Peak](https://github.com/Azure-Peak/Azure-Peak/tree/b77091997ddeb2f84861ede6d7a4df561d872eda/code/modules/fishing) by the Azure Peak contributors under AGPL-3.0. The fight uses the movement, bite timing, tackle effects and scoring from `minigame.dm`, `fish_movement.dm` and `Fishing.tsx`. Aurora simulates it on the server. The browser sends only input changes.

Azure Peak supplies the reeling gauge and the sprites for sunfish, plaice, cod, carp, eel, salmon, anglerfish and sturgeon. Gupper and orszi use Aurora's existing resting sprites from `icons/mob/npc/fish.dmi` ([PR #16736](https://github.com/Aurorastation/Aurora.3/pull/16736) by kyres1, with gupper artwork by Lancer).

The following icon sheets come from [Azure Peak at `b7709199`](https://github.com/Azure-Peak/Azure-Peak/tree/b77091997ddeb2f84861ede6d7a4df561d872eda), credited to the Azure Peak contributors under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).

| File in `icons/obj/fishing/` | Original path |
| --- | --- |
| fishing.dmi | icons/roguetown/items/fishing.dmi |
| fishing_hud.dmi | icons/hud/fishing_hud.dmi |
| tools.dmi | icons/roguetown/weapons/tools.dmi |
| misc.dmi | icons/roguetown/items/misc.dmi |
| raw_fish.dmi | modular/Neu_Food/icons/raw/raw_fish.dmi |

In `tools.dmi`, `rod_bare` is a copy of `rod` with the dangling line and hook removed. All original states are unchanged.
