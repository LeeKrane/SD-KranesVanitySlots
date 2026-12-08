# SD-KranesVanitySlots

UE4SS Lua mod for SurrounDead that adds vanity slots: show a different look on a worn clothing or armor slot while the real item keeps its stats. Source in `mods/SD-KranesVanitySlots`.

![Wardrobe slot list](showcase1.jpg)
![Wardrobe slot looks](showcase2.jpg)

## Requirements

SurrounDead 0.8.0 and UE4SS 4.0.0 (the copy bundled with SDCoop works). Works fine in multiplayer (tested with SDCoop). In co-op every player must run it, same version.

## What it does

> **Open your inventory, then press Ctrl+F2 to open the wardrobe.** It does not open outside the inventory.

Per-slot vanity for Torso, Legs, Feet, Gloves, BodyArmor, Headwear, Facewear, Eyewear, Accessory and Backpack. Accessory covers the tactical headset and the scarf or shemagh. A vanity only changes how the worn item looks on your character. The real item, its stats, the inventory and your saves are not touched.

- Same-slot looks only: a Torso look comes from torso items, a Legs look from legs items, and so on.
- Wardrobe: open it with Ctrl+F2 (inventory open). It opens on the slot list, which shows each slot's look, what you wear and a status. Click a slot to open its looks beside the list; Back returns to the list. The preview frames the slot or the whole body. "Reset all looks" asks first, then sets every slot back to what you wear. The result shows live on the character. Change the key in `Scripts/config.lua`: `WardrobeKey` (a UE4SS `Key` name, default `F2`) and `WardrobeModifier` (a `ModifierKey` name, default `CONTROL`). An unknown name logs a line and falls back to the default.
- One vanity per install, not per save or character. It is stored in `Saved/SaveGames/KranesVanitySlots.txt`.
- Hide item: the slot looks empty while the real item stays worn and keeps its stats. Show worn item removes the look.
- Looks with the same name get a short tag (for example "Heavy Coat · 2") to tell them apart.
- Taking the real item off shows an empty slot, putting it on shows the look again.
- Co-op sync runs over a `VS1|` message channel. SDCoop re-dresses a client's own character every 2 s; the mod re-applies the look in a pre-hook, so there is no flicker.

## Install

Unzip the release archive into `Binaries/Win64/ue4ss/Mods/` (it contains the `SD-KranesVanitySlots` folder), or copy `mods/SD-KranesVanitySlots` from this repo there (keep the folder name, `enabled.txt` inside).

## Uninstall

Remove the mod folder. Your saves stay vanilla. Only `KranesVanitySlots.txt` remains and can be deleted.

## Limits

- The wardrobe switches to third person while open and restores first person on close, so head items show in the preview. It also blocks camera drag while open.
- No inventory marker and no context-menu entry.
- Hair and beard visibility stays the game's, so a look over a hair-hiding helmet may look odd.
- Known fault: clearing a vanity on a worn small shemagh (Shemagh2) leaves the real shemagh slightly low until you take it off and put it on again. The scarf is not affected.
- Known issue: pressing the first-person key many times very quickly while the wardrobe is open can crash the game. Press it normally.
- Swapping or changing the real item can make the look flash or vanish for a moment before it returns.
- Restart the game after changing `config.lua`.
- `debug` in `Scripts/config.lua` (default `false`): log every step to `UE4SS.log` with the prefix `[SD-KranesVanitySlots] debug:`. Turn on only when reporting a problem. Errors are always logged.

## Tested

All slots, the wardrobe and co-op (host plus one friend) on Linux (Proton). Not tested: the female character, Windows, looks with alternate colours, a broken `config.lua`. Details: `TESTING.md`.

## License

MIT, see `LICENSE`.
