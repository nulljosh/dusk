# Dusk

Survivors game for the Mac. SpriteKit, no dependencies, xcodegen.

- `Rules.swift`: art, items, enemies, perks. `Game.swift`: simulation, input, bot. `Draw.swift`: camera, HUD, menus. `Film.swift`: self-check and video renderer.
- After any change run `Dusk --check`. Same seed must give the same run, so only use `rng` inside `step`, never in drawing.
- The bot, check and film never touch saved coins or best time (`saves`).
- Balance lives in `Game.add` (enemy health), `xpNeeded` and `spawn`.
