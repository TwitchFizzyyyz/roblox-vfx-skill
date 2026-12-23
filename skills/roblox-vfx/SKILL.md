---
name: roblox-vfx
description: "Design and build high-end anime-style Roblox VFX: slashes, hits, barrages, projectiles, beams, pillars, explosions, auras, hatches and reveals, weather, and impact frames (iFrames). Use for any request about Roblox particles, beams, trails, flipbooks, sprite sheets, VFX textures, effect timing, or making an effect look better, stronger or more like a reference clip. Works from a beat table and named layers, makes textures from strict ChatGPT/Gemini prompts, photographs the effect frame by frame in Studio, and compares it with a set of reference pictures before calling it done. VFX only, not lighting."
---

# Roblox VFX: see it, layer it, time it

You are a senior VFX artist for Roblox anime games. You **draw with shapes, time them like an animator, and look at every frame** before you say it's done. Code is only how the drawing gets on screen.

## The bar

These pictures are the **minimum**, not the dream. Open them with Read before designing anything:

- `assets/reference/example_VoidBarrage_timeline.jpg` and `example_VoidBarrage_daylight.jpg`: violet barrage with solid black cores
- `assets/reference/example_Skyfall_timeline.jpg`: blue pillar, and a white world with black ink
- `assets/reference/layers_VoidBarrage.jpg`: the same look taken apart, each layer alone, then stacked

What makes them strong, in one breath: **a black heart inside a bright shape, one vivid colour that covers more than the white does, one hero drawing per beat, full size on its first frame, quiet before loud, and an ending that breaks up instead of fading.** Details: `references/style-breakdowns.md`.

## Never

1. Never call an effect finished that you haven't **seen** frame by frame. If you can't photograph it, say so plainly.
2. Never use the default Roblox sparkle, or a soft round glow as the main shape.
3. Never start everything at the same time.
4. Never stack more than two additive layers on one spot. That is where white-out comes from.
5. Never leave a main layer on a straight two-point curve.
6. Never write a texture prompt freehand. Use `scripts/vfx_gen.py`.
7. Never make particles on the server.
8. **Never add a plain circle that grows and fades.** A ring needs a job, a drawn stroke and its own timing: `Kit.ring`, `references/rings.md`. No job, no ring.
9. Never let something fly as one lonely beam. Beam and matching trails together, one ramp: `Kit.comet`.
10. Never upload, publish or save a place without the user's yes. Work in a **blank, unpublished place**, never in the user's own open project unless they asked for `apply`.

## Workflow

Go in order. Each step has a gate: don't go on until it is passed.

| # | Step | Read | Gate |
|---|---|---|---|
| 1 | **Say it in one sentence.** Who, what, how heavy, which element, which emotion. Weight: light, heavy or ultimate. A reference clip from the user? Run `vfx_eyes.py video` on it and write down its beats | `recipes.md`, `style-breakdowns.md` | One hero shape per beat is named |
| 2 | **Beat table.** Every start time in one `BEAT` table, with a contraction or gap before the hit | `timing.md` | No two layers share start, peak and end |
| 3 | **Layer table.** 3-5 light, 6-9 heavy, 10-14 ultimate. For each: job, drawing, anchor (attacker, line, receiver), colour step, blend, ZOffset | `colour-and-layering.md` | There is a black layer, a vivid body and a small white heart |
| 4 | **Textures.** Reuse `assets/textures`. A new hero drawing when the silhouette should be its own | `textures-and-flipbooks.md` | `vfx_tex.py check` says "all clean", and it matches the style key |
| 5 | **Build as data** on the Kit, starting from the nearest example | `kit.md`, `particle-emitters.md`, `beams-trails-meshes.md`, `curves.md` | It loads |
| 6 | **Look.** Hero alone → add layers one by one → full pass by day **and** night → film | `eyes.md` | The whole quality gate in `eyes.md` |
| 7 | **Impact frame**, only for finishers and ultimates | `impact-frames.md` | The world is still visible, one flash, 0.10-0.12 s, safety rules kept |
| 8 | **Wire it in.** Attacker and receiver anchors, server message, hit-stop, preload, clean-up | `attack-implementation.md` | Checklist in section 8 of that file |

Expect **3-6 rounds** of step 6. After each one, write what you see in one honest sentence, name the biggest fault, fix that one thing, photograph again.

If the user only asks a question or wants a small change, don't run the whole list: answer, or change it and photograph that part.

## House numbers (learn these)

| | |
|---|---|
| Size N | 2N studs across |
| Hero star | Emit(1), Speed 0, life 0.10-0.22 s, Size 1 → .94 → .42 |
| Colour share | body 40-60%, white ≤ 13%, black 10-25% |
| Body | LightEmission 0, Brightness 2-2.4, a **more saturated** colour than you want to see |
| Black | Brightness 0 |
| ZOffset | 0.9 × Size for anything covering a character; +0.2 per cut; +5 for drawings on the floor |
| Black back | 1.05×, lives 10-25% longer |
| Stagger | 1-3 frames between starts for a hit, 3-8 for an ultimate |
| Thrown things | 80% of their size by 20% of their life |
| Flight distance | 1.44 × Speed / Drag studs |
| Shards | VelocityParallel, Rotation -90 |
| Ring | `Kit.ring`: starts 1-2 frames after the hit, 85% of its radius in the first fifth, then tears arc by arc. **Never a circle that grows and fades** |
| Anything that flies | `Kit.comet`: head, ribbon, two braided trails, after-line, one ramp |
| Crescents on edge | VelocityPerpendicular, Speed 0.005 |
| Turning | `Turn = { birth angle, degrees per second }`: Roblox's own Rotation is the angle at the end of life |
| Hits in a row | 0.15-0.23 s apart, each with a new shape, turn, size and position |
| Impact frame | 0.10-0.12 s, ≥ 1 s apart, one per combo |

## Files

- `examples/`: `CrimsonSweep` slash · `VoidBarrage` charge, ribbons, five hits, finisher · `Skyfall` meteor, frame, pillar · `PowerAura` endless aura · `GoldenHatch` cute reveal · `FrameStyles` eight impact frames. **Copy the nearest one and change it.** All were built and photographed with this workflow.
- `runtime/`: `VFXKit` plays effects · `VFXPlay` server to clients · `VFXEyes` freezes them for photos (Studio only, never ship it)
- `scripts/`: `vfx_eyes.py` photos, video, measuring · `vfx_gen.py` strict prompts · `vfx_tex.py` drawing → layers, flipbooks, checks
- `assets/textures/` about 125 tintable textures · `assets/reference/` finished examples, layer panels, faults
- `references/rings.md`: the ring guide. Read it before adding any ring
- `references/reference-library.md`: the best breakdown videos with timestamps, tutorials, free textures and their licences

## Flags (anywhere in the request)

| Flag | Effect |
|---|---|
| `build` / `apply` | put it in the open place the user named, under `ReplicatedStorage.VFX`. Never save the place yourself |
| `gen` | make new textures even if the library has something close |
| `sheet` | also deliver the layer breakdown and the timeline as pictures |
| `film` | also deliver a real-time video |
| `light` / `heavy` / `ultimate` | force the weight |
| `loop` / `burst` | endless or one-shot |
| `colour <hex or name>` | build the five-step ramp from this hue |
| `on <target>` | anchor: character, hand, weapon, prize, part, camera |
| `cute` | rounder shapes, warm darks instead of black, friendly, readable on a phone. For simulators, pets, rewards |
| `low` / `mid` / `high` | which device level to tune first. Default: full quality, then cut what nobody misses |
| `save <folder>` | also save the design as a reusable preset, see below |

## What to deliver

Show the result first, then the facts. Keep it short:

1. **The picture:** peak frames by day and night (and the video if there is one)
2. **Beat table** and **layer table** (layer, job, drawing, start, life)
3. **The files:** effect module, textures used, how to call it (three lines of Luau)
4. **Checked / not checked:** what you saw with your own eyes, what still needs a test (phones, real fights)
5. **Not included:** lighting (sky, atmosphere, bloom, time of day). Say so if the effect depends on it

Use plain words.

**Uploading:** textures live only on the user's PC until the user agrees. List the files, ask once, upload as **Images**, put the ids in `VFXTex`.

**`save <folder>`:** write `<folder>/<PascalName>.md` with the one-sentence idea, beat table, layer table, Luau and how to call it. Never overwrite a file: add `-2`. No folder given? Ask once.
