<img src="icon.svg" width="96" height="96" alt="Dusk icon: a mage in front of the setting sun">

# Dusk

![version](https://img.shields.io/badge/version-v3.0.0-blue) [![check](https://github.com/nulljosh/dusk/actions/workflows/check.yml/badge.svg)](https://github.com/nulljosh/dusk/actions/workflows/check.yml) ![license](https://img.shields.io/badge/license-Apache%202.0-green)

A small survivors game. You move, your weapons fire on their own, and the crowd keeps growing. Last ten minutes, kill the boss, and let the sun out.

<img src="docs/brand/play.gif" width="720" alt="Dusk being played: a growing crowd, then the Warden, the Ferryman and the Old Tree">

**[Play it at dusk.jaybulb.com](https://dusk.jaybulb.com)** or [download it](https://github.com/nulljosh/dusk/releases/latest) for Mac, Windows or Linux. Free, no ads, no account.

- **Three fields:** the Field, the Marsh and the Orchard, each with its own crowd and boss
- **Five heroes:** Mage, Knight, Witch, Ranger and Monk, each with a first weapon of their own
- **Seven weapons:** get one to level 5, own its partner, and it can evolve

## Controls

| | |
| --- | --- |
| Move | WASD, arrows, a game pad or a finger |
| Pick an upgrade | 1, 2, 3 or click |
| Pause | P or Esc |
| Music off | M |
| Settings, almanac | O, B |

The first time you press Play there is a one minute lesson. Hearts heal, magnets pull in every gem, bombs clear the screen. Shoot a powder keg to set it off, or touch it and run.

## Build

Godot 4.7, no plugins:

    godot --headless --path . --import
    godot --path .

Self-check, no window: `godot --headless --path . -- --check`

[Roadmap](docs/ROADMAP.md) · [Design](docs/design.md) · [Brand](docs/brand.md) · [Privacy](docs/PRIVACY.md) · [Apache License 2.0](LICENSE)
