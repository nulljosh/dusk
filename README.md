<img src="icon.svg" width="96" height="96" alt="Dusk icon: a mage in front of the setting sun">

![version](https://img.shields.io/badge/version-v2.0.0-blue) [![check](https://github.com/nulljosh/dusk/actions/workflows/check.yml/badge.svg)](https://github.com/nulljosh/dusk/actions/workflows/check.yml) ![license](https://img.shields.io/badge/license-Apache%202.0-green)

Dusk is a small survivors game. You move, your weapons fire on their own, and the crowd keeps growing. Last ten minutes, from sundown to the red moon, then kill the Warden and let the sun out. Beat it and the Marsh opens: new water, new enemies, and the Ferryman. Past the Marsh is the Orchard, where the fruit gets up and one of the trees is looking at you.

<img src="docs/brand/social.png" width="720" alt="Dusk: three heroes and a crowd of monsters under a setting sun">

[Download](https://github.com/nulljosh/dusk/releases/latest) for Mac, Windows or Linux, or see it at [dusk.jaybulb.com](https://dusk.jaybulb.com).

WASD or arrows to move. 1, 2, 3 or click to pick an upgrade. P or Esc to pause. M turns the music off.

The first time you press Play you get a one minute lesson, and How to play brings it back.

Pick a hero with 1 to 5: Mage, Knight or Witch, the Ranger once you have lasted five minutes, or the Monk once you have lasted eight. Each has their own first weapon. Kills earn coins, and coins buy upgrades you keep (6 to 9 on the title screen). Tab changes the field, O opens settings, B opens the almanac. A game pad works everywhere.

Hearts heal, magnets pull in every gem, bombs clear the screen. Lantern Jacks drop chests. Shoot a powder keg to set it off, or touch it to light the fuse and run. One lost thing turns up in every run, and the almanac keeps it. Get a weapon to level 5 and own its partner (shown on the card) and it can evolve.

## Build

Made with Godot 4.7, no plugins. Open the folder in Godot and press play, or:

    godot --headless --path . --import
    godot --path .

Self-check, no window: `godot --headless --path . -- --check`

Every picture is drawn by `python3 tools/art.py`. How it should look is in [docs/design.md](docs/design.md), the logo and colours are in [docs/brand.md](docs/brand.md), and what comes next is in the [roadmap](docs/ROADMAP.md).

## Privacy and license

Dusk never goes online and collects nothing: [privacy policy](docs/PRIVACY.md). It is under the [Apache License 2.0](LICENSE).
