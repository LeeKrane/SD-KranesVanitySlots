# SD-KranesVanitySlots tests

Game 0.8.0, Linux (Proton), single player and co-op (host plus one friend). Automated: `lua selftest.lua` in `mods/SD-KranesVanitySlots/Scripts` prints `selftest ok`.

## In-game status

| Feature | Status |
|---|---|
| Torso, Legs, Feet, Gloves, BodyArmor: set, change, clear, take-off and put-on, save and reload | tested |
| Headwear, Facewear, Eyewear, Accessory (headset, scarf, shemagh), Backpack | tested |
| Inventory, item stats and saves unchanged | tested |
| Wardrobe hotkey (Ctrl+F2) and live preview (about 30 fps) | tested |
| Wardrobe blocks camera drag (left, right, middle mouse); third person while open, first person restored on close | tested |
| Co-op sync with SDCoop: set, clear, late join, reconnect, respawn, save and restart | tested |
| Clearing a vanity on a worn small shemagh | known fault: the real shemagh stays slightly low until re-equipped |
| Rapid first-person key presses while the wardrobe is open | known issue: can crash the game |
| No stutter every 2 s with all looks worn; looks follow a swapped or re-worn item, single player and co-op | tested |
| Swapping or changing the real item | known behaviour: the look flashes or vanishes for a moment |
| Wardrobe slot list: states (look on, not worn, hidden, no look), slot looks with Back, worn line, look grid, This slot / Whole body, Turn, Reset all looks with its confirmation, Close Wardrobe, Esc closes everything | tested |
| Hide item on clothing and head slots: slot looks empty, stats unchanged, survives save and reload | tested |
| Hide item in co-op: the other player sees the slot empty | tested |
| Same-name looks show a variant tag | tested |
| Broken `config.lua` falls back to defaults | not tested |
| `debug = true` writes `debug:` lines to `UE4SS.log`; `false` writes none | not tested |
| Female character, Windows, looks with alternate colours | not tested |

## Checklist before a release

1. Restart the game with the mod. Open the inventory, press Ctrl+F2, set a look on every slot, close the wardrobe: the looks show and the stats do not change.
2. Take items off and put them on: the slot shows empty, then the look returns.
3. Save, quit, reload: looks return without pressing a key.
4. Open the wardrobe in first and third person: the camera does not move on mouse drag, the head shows in the preview, the perspective is restored on close.
5. Set Hide item on Torso and Headwear: the slot looks empty, the slot list shows "Hidden". Take the item off and put it on: still hidden. Save, quit, reload: still hidden.
6. Co-op, host and friend: each sees the other's looks. Host sets Hide item on Torso and Headwear: the friend sees both slots empty; Show worn item brings them back for the friend. Friend sets Hide item on their own Torso and Headwear and waits 5 s: both stay empty on both screens. Change a look, reconnect, respawn, restart: no crash, no look inside the head.
7. Unzip the release archive into a clean `Mods` folder: only `enabled.txt` and `Scripts/*.lua` (no `selftest.lua`).
