# Steam page, ready to paste

Nothing here has been sent to Valve. Sizes and rules were read from Valve's own pages on 2026-12-23.

## Name
Lantern Jack (the pumpkin monster in the game). Steam's search showed no game called that on 2026-12-23. Trademarks have not been checked.

Why not Dusk. Checked on 2026-12-23: DUSK (2018) is a hit shooter with over 22,000 reviews and a spin-off, and Dusk Survivors, in our own genre, is marked coming soon. The site and downloads can stay Dusk; only the Steam page and its banners use the other name.

## Short description (300 characters at most)
Night is coming and you are outside. Move, and your weapons do the rest. Pick upgrades, evolve them, and hold out for ten minutes against a crowd that never stops growing. Then kill the Warden and let the sun back in.

## About this game
The sun goes down. They come out.

Lantern Jack is a small survivors game in chunky pixels. You only move. Your weapons fire on their own, every kill drops a gem, and every level gives you a pick of three.

- Five heroes, each with their own first weapon: Mage, Knight, Witch, Ranger and Monk
- Seven weapons that evolve when you find their partner: Bolt turns into Storm, Blades into Halo
- Three fields, the Field, the Marsh and the Orchard, each with its own enemies and its own boss
- Powder kegs: shoot one, or light the fuse and run
- Eight keepsakes to find, one a run, and an almanac that remembers everything you met
- Coins you keep between runs, spent on upgrades
- Won already? Stay out past dawn and see how long you last

No ads, no accounts, nothing to buy inside the game. It never goes online.

## Tags to ask for
Action Roguelike, Bullet Heaven, Pixel Graphics, Survival, Singleplayer, 2D, Arcade, Controller, Casual, Indie

## Features to tick
Single-player. Full controller support: `--check pad` plays every screen with a pad and nothing else. A real pad in a real hand is still to do. Steam Cloud, set up as below. Achievements once the list below is on Steam. No trading cards.

## Achievements
The sixteen deeds in `scripts/deeds.gd`. The game keeps them itself; Steam gets the same ids and names, plus a picture each.

## Cloud saves
Steam's Auto-Cloud can copy the save with no code. One file, `save.cfg`, in the folder `Dusk` under each system's own place:

| System | Root to pick |
| --- | --- |
| Windows | WinAppDataRoaming |
| macOS | MacAppSupport |
| Linux | LinuxXdgDataHome |

Leave `runs.log` and `logs` out. They belong to one computer.

## System requirements (a safe guess, not measured on old machines)
Any 64-bit computer from about 2015 with OpenGL 3.3. 2 GB of memory. 200 MB of disk. Windows 10, macOS 11 or a current Linux.

## Content survey
- Violence: cartoon pixel monsters burst and leave small stains. No people are hurt apart from the hero falling over.
- No sex, drugs, gambling, swearing or chat.
- AI, made before release: yes. "The art, sound and music are produced by code written with an AI assistant. The store text was written with one too."
- AI, made while playing: no.

## Pictures
| Steam slot | File |
| --- | --- |
| Header, and library header | `header_920x430.png` |
| Small capsule | `small_462x174.png` |
| Main capsule | `main_1232x706.png` |
| Vertical capsule | `vertical_748x896.png` |
| Library capsule | `library_600x900.png` |
| Library hero | `hero_3840x1240.png` |
| Library logo | `logo_1280x512.png` |
| Shortcut icon | `shortcut_256x256.png` |
| App icon | `app_184x184.jpg` |

All drawn by `python3 tools/art.py --steam`, apart from the JPG, which `sips` makes from it.

## Open
- [ ] Joshua: sign up at partner.steamgames.com, pay the US$100, do the identity, bank and tax forms
- [ ] Joshua: the price
- [ ] A trademark search for Lantern Jack before paying
- [x] The Steam build shows Lantern Jack on its title screen and window
- [ ] Five screenshots at 1920x1080, and the trailer at 1080p
- [ ] A build for each system uploaded with steamcmd, then five minutes played through Steam itself
- [ ] Coming Soon page up at least 14 days before release
