# Two strong looks: what is in them and why they work

These notes come from studying two clips frame by frame. The clips belong to their makers, so **no stills are included**: the pictures named here are our own builds of the same ideas. Open those before you design anything; the words only tell you what to look for.

| Clip | Source | Our build |
|---|---|---|
| **A. Violet barrage** (9 s, 30 fps) | sloh, ["Roblox VFX portfolio #1"](https://www.youtube.com/watch?v=qeO-CVYtoOM) | `example_VoidBarrage_*`, `layers_VoidBarrage` |
| **B. Blue meteor** (60 fps) | maker unknown, so there is no link. If you know it, please open an issue | `example_Skyfall_timeline`, `layers_Skyfall` |

Match the **method**. Never copy anyone's drawings or textures.

Our builds, photographed in Studio, with every layer shown alone and then stacked:
`layers_VoidBarrage.jpg`, `layers_Skyfall.jpg`, `example_VoidBarrage_timeline.jpg`, `example_Skyfall_timeline.jpg`, `example_VoidBarrage_daylight.jpg`. The code is in `examples/`.

## Why they hit so hard

1. **Black is a paint, not an absence.** A solid black star sits in the middle of the brightest shape. White next to black is the strongest contrast a screen can show, so the core looks blinding without the picture being white. In clip A true white never passes 13% of the effect's own pixels, even on the hits.
2. **Colour lives in the middle step.** 45-68% of the effect's pixels are strongly coloured, only about 3.5% are washed out. The colour is a flat body between the white and the black, not a glow laid over everything.
3. **One hero shape per beat.** Each hit is one readable silhouette. Rings, shards and ribbons are quieter and arrive a moment later.
4. **Full size on frame one, then smaller.** The release star appears at about 4x the charge orb on its first frame, is smaller on the next and gone in about 0.1 s. Things that grow into view look soft; things that are suddenly there look violent.
5. **Quiet before loud.** Charge covers 6-8% of the screen, the gap before the hits only 1%, the hits up to 18.6%. The gap is what makes the first hit feel big.
6. **It is redrawn, not scaled.** Every hit has another silhouette, turn, tilt and size. Shapes change every 2-4 frames like hand animation.
7. **It ends by breaking up.** Crescents are eaten from their ends, ribbons unwind, the beam narrows. Nothing simply fades.

## Clip A, layer by layer

Palette, light to dark: `FDEEFF` `E6C5FE` `C3A2FC` `9274F4` `634CDC` `3B2DA2` `221C65` `000000`.
Two thin wire spheres stand in for the fighters: **left = attacker, right = receiver**. Everything is hung on those two points or on the line between them.

| Time | Layers, back to front | How to build each in Roblox |
|---|---|---|
| **Charge** 1.27-4.07 s | One-frame cross glint opens it and returns at uneven moments · soft violet glow, largest first, then drawn in · black spiky disc · white-violet spikes erupting round it (full by +0.23 s) · small black crescents orbiting · flecks breaking off · fibrous ribbons with square leading ends | Glint: `flare`, 0.09 s, LightEmission 1. Glow: `glow`, LightEmission 0.4, low opacity. Core: `core_*` set, **re-emitted every 0.12-0.15 s with a new rotation and size**, not one spinning picture. Flecks: inward sphere emitter |
| **Release** 4.10 s | Four-lobed flame star with a solid black star core | One emitter per cut of ONE drawing: halo, back, body, hot, ink. Life 0.10-0.12 s. Size keys start at 1 and fall |
| **Gap** 4.2-4.8 s | One thin ribbon on a high arc, nothing else | Two or three `ribbon` layers, width under 3 studs |
| **Hits** 4.80-7.1 s, one every 0.17-0.23 s | Star flash 2-4 frames → tilted crescent ring 3-6 frames → tapered shards → dark crescents that linger into the next hit | Star set 0.12 s. Crescent flipbooks, VelocityPerpendicular, a different tilt each hit, starting 0.03 s after the star. 7 shards per hit, Drag 9 |
| **End** 7.3-7.7 s | Crescents erode from the thin ends, last flecks | 4x4 OneShot flipbook with the erosion drawn in, `FlipbookBlendFrames = false` |

Measured numbers to aim for (the effect's own pixels, still camera, dark map): cover 6-8% charging, 8-19% on hits, about 1% in the gap · vivid 45-68% · white 5-13% · washed under 5% · the black core is about 40% of the star's width · the "white" fill is really pale lilac.

## Clip B, layer by layer

Palette: `F5FEFF` `BEDFFD` `96B6F1` `6C8ADF` `2C3A8D` `0E204A` `010417`, plus **one tiny accent** of orange-red. The accent covers almost nothing, and that is why it works.

| Time | What happens | Why |
|---|---|---|
| Sky charge, about 1.3 s | Lightning web shell round a small bright core, swirl rings, one thin red arc | A small, busy, high-contrast thing makes people look up |
| Fall, about 0.5 s | Spiky ball with a tapered tail | Fast. The tail points back to where it came from |
| Contact, 13.80 s | Spike burst 4-8 frames, faint dome, ground ring | A first, smaller hit |
| Build-up, about 1.1 s | Small glow holds and tightens | A second breath in. Suspense, with something always moving |
| **Impact frame**, 14.90-15.00 s | 7 frames at 60 fps. The world goes white **with the floor and horizon still visible**; the effect and the character are solid black. The black drawing changes: splat → cone → full pillar | It ends the suspense, resets the eye, and **hides the swap** |
| Payoff, 15.02 s | The pillar is already full size when colour returns, then settles thinner by 15.33 s | Nobody ever sees it grow |
| Body, to 18.1 s | White core beam · dark diagonal bands spiralling in front · 4-6 blue ribbons · ground splash and ring · dark navy smoke at the foot | A bright column needs dark things crossing in front or it is a white rectangle |
| Shutdown, 18.1-18.7 s | Bands go first, ribbons unwind, the core **narrows to a hairline**, smoke stays about 1 s, ground glow last | Each layer leaves in its own way at its own time. The beam loses width, not opacity |

## How the layers lock together (read `layers_VoidBarrage.jpg` left to right)

| # | Layer | Alone it looks like | Its job |
|---|---|---|---|
| 1 | Halo, additive | a soft violet blob | puts colour in the air **around** the drawing. Never on top |
| 2 | Black back, 1.05x | a black splat | the outline. It is what makes the effect readable in daylight |
| 3 | Body colour | a flat violet flame star | carries the colour |
| 4 | Hot fill, 0.86x | a pale smaller copy | reads as light. Because it is smaller, a violet rim stays all round it |
| 5 | Black core | a black star | makes the hot fill look brighter than white |
| 6 | Drawn ring (`rings.md`) | an uneven, tilted band of brush strokes | gives depth and says "energy passed through here" |
| 7 | Shards | thin needles | carries the direction and the speed outwards |

Layers 2-5 are cuts of **one drawing** (`vfx_tex.py layers`), so they line up to the pixel. That is the difference between "designed" and "a pile of particles".

`layers_Skyfall.jpg` does the same for a pillar: glow → black back → ragged body → pale shoulder → white core → dark and pale climbers in front → splash ring → front ring → crack. Look at panels +5 and +6: the white core alone is a neon tube; the climbers crossing it turn it into energy.
