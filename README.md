<img src="icon.svg" width="96" height="96" alt="Lantern Jack icon: the setting sun, carved like a pumpkin">

# Lantern Jack

![version](https://img.shields.io/badge/version-v3.1.0-blue) [![check](https://github.com/nulljosh/lantern-jack/actions/workflows/check.yml/badge.svg)](https://github.com/nulljosh/lantern-jack/actions/workflows/check.yml) ![license](https://img.shields.io/badge/license-Apache%202.0-green)

A small survivors game. You move, your weapons fire on their own, and the crowd keeps growing. Last ten minutes, kill the boss, and let the sun out. Next stop: Steam.

<img src="docs/brand/play.gif" width="720" alt="Lantern Jack being played: a growing crowd, then the Warden, the Ferryman and the Old Tree">

**[Play it at lanternjack.jaybulb.com](https://lanternjack.jaybulb.com)** or [download it](https://github.com/nulljosh/lantern-jack/releases/latest) for Mac, Windows or Linux. Free, no ads, no account.

- **Three fields:** the Field, the Marsh and the Orchard, each with its own crowd and boss
- **Five heroes:** Mage, Knight, Witch, Ranger and Monk, each with a first weapon of their own
- **Seven weapons:** get one to level 5, own its partner, and it can evolve
- **Sixteen deeds:** from lasting five minutes to winning with almost nothing left

## Controls

| | |
| --- | --- |
| Move | WASD, arrows, a game pad or a finger |
| Pick an upgrade | 1, 2, 3 or click |
| Pause | P or Esc |
| Music off | M |
| Settings, almanac | O, B |
| Frames a second | I |

The first time you press Play there is a one minute lesson. Hearts heal, magnets pull in every gem, bombs clear the screen. Shoot a powder keg to set it off, or touch it and run.

## Build

Godot 4.7, no plugins:

    godot --headless --path . --import
    godot --path .

Self-check, no window: `godot --headless --path . -- --check`

## Credits

Inspired by Alex Sagherian.

[Roadmap](docs/ROADMAP.md) · [Design](docs/design.md) · [Brand](docs/brand.md) · [Privacy](docs/PRIVACY.md) · [Apache License 2.0](LICENSE)
