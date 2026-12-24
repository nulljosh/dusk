# Lantern Jack design system

One idea runs through everything: **the sun is going down, and you are the lamp.** Yours is warm light. Theirs is colour in the dark.

## Pixels
- One art pixel is 3 screen pixels in the field. Nothing in the field is drawn at another size. A bigger enemy gets a bigger drawing, never a stretched one.
- Nothing turns off the grid. Blades and bolts have drawn frames for each angle.
- On panels, art and letters may be 2, 3, 4, 5, 6 or 8. Whole numbers only.
- Light comes from the top left. Shade by planes, never inward from the outline.

## Colour
26 colours, in `PAL` in `tools/art.py`. See `brand/palette.png`. Do not add one without taking one out.

| Who | Colours | Why |
| --- | --- | --- |
| Heroes | Any, plus an ink outline and a cream rim | The only sprites with a light rim, so you never lose yourself |
| Your weapons | Lamp, sun, amber | Warm light always means yours |
| Bat, ghoul, bones, brute | Violet, green, bone, red | One loud colour each, dark outline, no rim |
| Lantern Jack | Amber head, wine cloak | A chest is inside |
| The Warden | Violet, the sun caged in its chest | Break it and the sun gets out |
| The Orchard | Red fruit, bark brown, wasp orange | Autumn, and it is looking at you |
| The Old Tree | Green crown, bark, embers in the eyes | The only boss with leaves, so you know which tree to run from |
| Gems | Aqua, lime, lilac | Small, big, huge |

## The night
The field is stored as eight ramp steps, not colours. `scripts/night.gd` recolours it by the clock.

| Time | Field |
| --- | --- |
| 0:00 | Sundown, plum and amber |
| 1:40 | Last light, violet and coral |
| 3:50 | Night, indigo |
| 7:00 | Deep night, blue |
| 9:40 | Before the bell, violet |
| 10:00 | The Warden, red moon |
| You win | Dawn, rose and gold |

The ground changes fully. Enemies take a light tint. Heroes, gems and weapons never change.

## Reading a crowd
- Ground stays dark and close in shade, so anything on it stands out.
- Every enemy has its own outline shape: bat wide, ghoul hunched, bones thin, brute square.
- Shadows are drawn first, then gems, then the crowd sorted by height, then your weapons.
- The aura is part of the ground, under everyone's feet.
- Stains take a dark colour from whoever left them, at 55%, under the shadows. The oldest of 260 goes first. Never bright enough to be mistaken for a gem.

## Motion
| What | Time |
| --- | --- |
| Hero walk | 4 steps, 125 ms each |
| Small enemies | 2 steps, 200 ms, each on its own beat |
| Bat | 3 frames, 110 ms |
| Hit flash | 80 ms |
| Death | 90 ms squash, then a 300 ms puff |
| Big kill | Half a second at quarter speed |
| Screen shake | Bites a little, bombs and big kills more |

## Panels and words
- Our own letters, capitals only, 6 tall. Every word has a one pixel ink drop.
- Panels are night fill, one bright edge, ink outside, one pixel notched from each corner.
- Edge colour carries meaning: violet at rest, cream under the pointer, sun when picked or evolved.
- Sizes: 8 for a headline, 5 for the clock, 3 for a line, 2 for a note.
- Words are short and plain. "You made it to dawn", not "Victory".

## Adding a sprite
Draw it in `tools/art.py`, run `python3 tools/art.py --preview DIR`, look at it, then look at it again in the CI `shots`.
Check: does it read as a solid black shape? Does it hold up at all six times of night? Is it ours, drawn from nothing?
