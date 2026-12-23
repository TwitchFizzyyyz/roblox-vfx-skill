# Impact frames: the deep guide

An impact frame is **a new drawing of the moment in two or three flat values, held for a tenth of a second**. It is not a white flash. A flash hides the picture; an impact frame *is* a picture.
Look first: `impact_frames_dark_map.jpg`, `impact_frames_day_map.jpg` (eight styles, both maps), the white frame in `example_Skyfall_timeline.jpg`.
(T) = tested by us in Studio, (R) = published by artists or standards bodies, (H) = house rule.

## 1. What it does

1. **Ends the suspense.** Everything before it leans towards this one picture.
2. **Resets the eye.** After a white world with black shapes, the colour that follows looks twice as strong.
3. **Hides the swap.** In `Skyfall` the meteor becomes a full-size pillar behind the frame. Nobody sees it grow.
4. **Tells the story in one picture:** who hit whom, from where, how hard.

It can't rescue a weak hit (R). Build the hit first, watch it without the frame, then add one.

## 2. The key idea: the world stays visible

The strongest version, and the one `Skyfall` uses: **the world turns pale but you can still see the floor, the horizon and the buildings, while the effect and the fighters are solid black.** Three values only:

| Value | What | Tone |
|---|---|---|
| Paper | sky, floor | 90-100% white |
| World lines | edges, far shapes | 70-85% grey |
| Ink | effect and fighters | pure black |

The grey step is what makes it a *place* and not a blank screen. It is also gentler on the eyes (R).

**How the Kit gets there (T).** Contrast alone turns a dark map into black mush. The Kit's `ink` mode instead removes colour, **raises the exposure** (it multiplies, so pure black stays black and everything else climbs to white), lifts the ambient light, puts a pale wall 600 studs behind the scene because a night sky ignores exposure, turns bloom, blur and depth of field off, and measures how bright the map already is so daylight isn't burnt out. All of it is put back afterwards.

## 3. The eight styles in `examples/FrameStyles.luau`

| # | Style | Recipe | Use for |
|---|---|---|---|
| 1 | **Ink morph** | `ink` world. Black drawing goes splat → burst → bigger burst, 2-3 frames each | The default for heavy hits and ultimates |
| 2 | **Speed lines** | `ink` + `lines` stamp that jumps 20-25° between drawings | Dashes, punches, speed |
| 3 | **Cut** | `black` world, one white stroke, then the same stroke twice as long and a third as wide | Blades. The wound line that follows keeps the same angle |
| 4 | **Spot colour** | `ink`, black drawing, one saturated accent inside it | Signature moves, rarity reveals |
| 5 | **Negative** | `negative`: the real picture inverted. The white-hot effect turns black by itself | Dark maps with a bright effect. Weak in daylight |
| 6 | **Two inks** | `duo` + `tint`: near-black and one colour, no white | Fire, curse, blood. Keep the tint out of pure red |
| 7 | **Dark room** | `black` world, white-hot drawing | Holy, electric. Follow it with something dark or saturated |
| 8 | **Cracked world** | `ink` + a `web` drawing that runs past the edges of the screen | The last hit of an ultimate only |

More ideas, all from the same parts:
- **Silhouette clash:** `ink`, both fighters black, a white star-shaped hole where the weapons meet.
- **Closing eye:** a black drawing with an empty centre shrinks onto the contact point over 3 drawings, then bursts.
- **Ink wipe:** a black slab slides off along the attack line. The payoff is behind it.
- **Tone step:** first drawing in ink, second the same drawing with one grey tone, third in body colour. It melts back into colour with no second flash.
- **Panel cut:** two or three slanted black bars leave only the eyes or the fist visible for 3 frames.
- **Frozen shards:** the world is ink, the shards keep creeping at speed 0.05.
- **Afterimage:** when colour returns, the same drawing stays 2 more frames as the payoff's black back. The frame seems to *become* the effect.

## 4. Animate the drawing, not the polarity

Flipping white-black-white-black is the beginner's version. It looks cheap and it is what triggers seizures. **Keep the world steady and change the ink every 2-3 frames.** All the energy, one flash.

What changes between drawings: reach (35% → 70% → 100%), shape (splat → spikes → full), or cut (whole → split → halves apart). What never changes: the contact point and the direction.

## 5. How long

| Purpose | At 60 fps | Seconds |
|---|---|---|
| Felt, not seen (tint, quick negative) | 2-3 frames | 0.03-0.05 |
| Seen as a picture | 4-6 | 0.07-0.10 |
| Hides a swap | 6-8 | 0.10-0.13 |
| Each drawing in a run | 2-3 | 0.03-0.05 |
| **The whole event, maximum** | 14 | **0.23** |

The meteor clip in `style-breakdowns.md` holds 7 frames. A Roblox creator tested 0.14 s (too long) and 0.08 s (a bit fast) and settled near 0.10 s (R). Start at **0.10-0.12 s**.

## 6. Where it goes

| Frame (60 fps) | What happens |
|---|---|
| -10 to -3 | Glow contracts, scene a little darker |
| -1 | Blank frame |
| 0-2 | **Contact drawing in colour.** Bodies touch. Hit-stop starts. Without this the viewer doesn't know what hit |
| 3 | Impact frame begins, everything frozen |
| middle | **Swap:** remove the charge, place the payoff at full size, move the camera, start the smoke |
| end | Unfreeze. Shake starts now, never during the frame |
| +1 | Payoff at its peak, **saturated or dark, never white straight after white** |
| +1 to +6 | Everything else arrives in the usual stagger |

Hit-stop must last at least as long as the frame, or the bodies seem to teleport.

## 7. Composition

- **One connected mass of ink**, 20-40% of the screen, with a white hole at the contact point.
- Contact point a third of the way in, not in the dead centre, unless the camera sits there for the whole move.
- The longest strokes run along the attack. Uneven lengths, uneven gaps.
- Fighters separated by at least a thin white gap, arms and legs away from the body.
- One quiet quarter of the screen with nothing in it.
- **Rough edges on the ink, clean edges on the people.** That is how the eye tells them apart.
- Test: show the frame alone for 0.1 s. Can someone say who hit whom, and from which side? If not, redraw.

## 8. Building one

```lua
{ n = "frame", kind = "iframe", at = 2.16, frames = { { mode = "ink", d = 0.12 } } },
{ n = "ink a", kind = "stamp", at = 2.16, dur = 0.04, on = "to", p = { tex = "splash_back", rot = -20 }, size = { {0, 12}, {1, 12.5} } },
{ n = "ink b", kind = "stamp", at = 2.20, dur = 0.04, on = "to", p = { tex = "core_back",  rot = 60  }, size = { {0, 15}, {1, 15.6} } },
{ n = "ink c", kind = "stamp", at = 2.24, dur = 0.04, on = "to", p = { tex = "star_back",  rot = 25  }, size = { {0, 24}, {1, 25} } },
```

- **Draw with `stamp`, not with particles (T).** Thin black particle tips dissolve against a white sky. A stamp is a BillboardGui on top of everything: it ignores light, fog and colour correction, so black stays black and one accent colour survives in a grey world.
- Particles that are already alive are turned to ink automatically (`Brightness = 0`), and fighters passed in `chars` get a solid black Highlight.
- A slow growth of 4% inside each held drawing keeps it from looking like a frozen game.
- `negative` needs real particles, because it inverts the picture. Put the star down one frame early.
- Custom frame: add `Kit.Frames.myMode = {...}` or override per frame: `{ mode = "ink", d = 0.05, exposure = 1.4, tint = Color3.fromRGB(225,235,255) }`. A cool or warm paper tint ties the frame to the effect's colour.

## 9. Faults we hit, so you don't have to (T)

| Symptom | Cause | Cure |
|---|---|---|
| Whole screen white, no shapes | too much exposure on a bright map | use the Kit's modes, they measure daylight |
| Black sky on a night map | sky ignores exposure | pale wall behind the scene (`sky` in the mode) |
| Grey halo round the ink | bloom or depth of field | switched off during the frame |
| Spike tips vanish | thin see-through pixels in a particle | use a stamp with a `_back` texture |
| Drawing turned the wrong way | GUIs turn clockwise, particles anticlockwise | `rot` in a stamp is already corrected |
| Payoff looks weak | white payoff after a white frame | first payoff frame saturated or dark |
| Particles draw over the black fighters, or not at all | Highlights and particles have their own order | keep the ink on a stamp |

## 10. How often, and safety

About 1 in 4,000 people can have a seizure from flashing, and many don't know it (R, Xbox). The game is played by children, so these are **hard rules**:

1. **At most 2 flashes per impact-frame event, and never more than 3 in any second in total** (R, WCAG). One steady `ink` world is one flash. Count the payoff burst and lightning too.
2. At least **1 second** between events on one screen. The Kit enforces it between different effects (`Kit.FrameGap`).
3. Never fill the screen with saturated red, never swap red and blue.
4. Speed lines: uneven widths and gaps, not reversed, short.
5. Full-screen frames **only for the people in the fight**. Everyone else sees the effect in the world. `VFXPlay` does this through `chars`.
6. Honour `ReducedMotionEnabled` (the Kit does) and offer a "Reduce flashes" setting (`VFXPlay.ReducedFlashes`). The replacement is hit-stop plus the ink stamp without the world change.
7. **One per combo, on the finisher.** If more than about 1 hit in 8 has one, it stops meaning anything (H).
