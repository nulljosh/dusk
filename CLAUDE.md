# Lantern Jack

Called Dusk until 3.1 (2026-12-23), because DUSK is a hit shooter on Steam. dusk.jaybulb.com sends people on. The save section is still `dusk`, so old saves load.

Survivors game in Godot 4.7 (GL Compatibility), no plugins. The first version was Swift and SpriteKit; it is in git history at v0.1.0.

- `scripts/sim.gd`: the whole game, no drawing. `rules.gd`: items, enemies, perks. `main.gd`: input, saves, drawing, menus. `night.gd`: field colours by the clock. `lesson.gd`: the tutorial. `deeds.gd`: achievements. `check.gd`: self-check. `tools/web.html`: the browser page (`site/play/`, not in git). `tools/mac_release.sh`: signs the Mac zip here. `docs/steam/`: store art. `film.gd`: screenshots and films.
- Same seed must give the same run: use `rng` only inside `sim.gd`, never in drawing. `sim.events` tells the drawing side what happened.
- All art comes from `tools/art.py`. Never edit `art/*.png`, `icon.svg` or `scripts/atlas.gd` by hand. Follow `docs/design.md`.
- After any change: `--check` (parts: pad, rules, replay, mage, knight, witch, ranger, marsh), then look at the `shots` artifact from the check workflow.
- No renders on the 8 GB iMac. Headless only, through `../vancouvervice/tools/vv_guard.sh`. Pictures come from the check workflow on any branch, films from `gh workflow run film.yml --ref BRANCH`, crowd timing from `bench.yml` the same way.
- The bot, check and film never touch saves (`filming`).
- After Joshua plays, read `~/Library/Application Support/Lantern Jack/runs.log`: one line a run, with the time, build, killer and frame rate (`crowd_fps` is the lowest with 250 or more enemies alive, 0 if there never were that many).
- Balance lives in `Sim.add` (enemy health), `xp_needed` and `_spawn`.
- Release: bump `config/version` in `project.godot`, the versions in `export_presets.cfg` and the README badge, then push a `v*` tag.
- Phones: never size the window on web or mobile, it makes everything draw huge. `tools/phone_test.js` opens the web build as an iPhone, and the release workflow runs it. Corners of the screen go inside `safe`, clear of the notch.
- iPhone app: `gh workflow run ios.yml --ref BRANCH` builds it and plays it in a simulator (by hand only, Macs on GitHub are scarce). For the App Store push to the branch `store`: `store.yml` builds the iPhone and Mac apps and the pictures, then `store-sign.py` in dotfiles signs them on this Mac. The store name is Lantern Jack Survivors, because the bare name is taken; text is in `docs/appstore/`. To send it to TestFlight: `gh workflow run ios.yml --ref BRANCH -f testflight=true`, which needs the three `ASC_` secrets named there.
- Site: `site/`, live at lanternjack.jaybulb.com. Deploy with `sh tools/site_deploy.sh`, or `site.yml` on GitHub, which runs it with the `CLOUDFLARE_API_TOKEN` secret: it fetches the browser game and the trailer from GitHub first, since neither is in git. Headline font is made by `tools/font.py`.
