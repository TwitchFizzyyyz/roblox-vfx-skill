# ParticleEmitter: the deep guide

(T) tested by us, (D) Roblox docs, (S) Roblox staff. Curves are in `curves.md`, blending in `colour-and-layering.md`.

## 1. Bursts or streams

- **Burst:** `Enabled = false`, call `:Emit(n)`. For anything that must appear: hero, ring, crescent, shards.
- **Stream:** `Rate`. Only for beds and filler. The cap is 400 a second per emitter, **100 on phones** (D), and the scaling with graphics quality has changed several times in 2026. Never build a key shape on Rate.
- A hero layer is **Emit(1)** with Speed 0. One particle, one drawing.
- `EmitCount`, `EmitDelay` and `EmitDuration` attributes are a plugin habit, not an engine feature.

## 2. Orientation decides what a drawing is

| Orientation | Behaves like | Use for | Must know |
|---|---|---|---|
| `FacingCamera` | a sticker facing you | hero stars, halos, smoke, glints | Rotation picks the turn |
| `FacingCameraWorldUp` | a sticker that stays upright | flames, pillars of light, grass | |
| `VelocityParallel` | a needle flying along its path | shards, sparks, rain, speed streaks | see the turn rule below |
| `VelocityPerpendicular` | a disc facing its path | crescents, magic circles | needs movement to know its direction: **Speed 0.005** |

**The turn rule (T, `fault_shard_direction.jpg`).** Our shards are drawn pointing up. With VelocityParallel: Rotation 0 flies sideways, 90 flies tail first, **-90 flies tip first**. Always photograph a new shard texture once.

**Rotation is the angle at the END (T, `rotation_test.jpg`).** Roblox draws a particle at `Rotation + RotSpeed × (time it has left)`. So a star with Rotation 34, RotSpeed 100 and Lifetime 1 is *born* at 134° and turns clockwise to 34°. Two consequences: the first frame isn't the angle you wrote, and **cuts of one drawing with different lifetimes drift apart**. In the Kit write `Turn = { 34, -30 }` (born at 34°, 30° a second clockwise). By hand: `RotSpeed = -speed`, `Rotation = start + speed × Lifetime`.

**Flat on the ground:** VelocityPerpendicular + `EmissionDirection = Top` + Speed 0.005 + ZOffset about 5.
**Tilted crescent:** the same with the host turned. `offset = CFrame.Angles(math.rad(68), 0, 0)`. Give every ring of a set a different tilt; two or three crossed tilts read as a sphere.

## 3. Properties worth setting, by job

| Job | Settings |
|---|---|
| **Hero star** | count 1 · Lifetime .10-.22 · Speed 0 · fixed Rotation · Size {0,1}{.3,.94}{1,.42 in} · Squash ±.25 · ZOffset 0.9 × Size |
| **Crescent** | count 1 · 4x4 OneShot · VelocityPerpendicular · Speed .005 · spin about 210 a second · Lifetime .27 · dark, lit and hot copies |
| **Crescent on edge** | count 1 · VelocityPerpendicular · Lifetime .2-.45 · Size {0,.3}{.25,.85 out}{1,1}. Whole rings are **not** particles: use `Kit.ring` |
| **Shards** | count 7 (hit) to 26 (finisher) · VelocityParallel · Rotation -90 · Speed 7-15 × D · Drag 9 · Spread 180,180 · Squash {0,2}{.4,1.2}{1,.4} · size envelope 40% · 2x2 sheet with `FlipbookStartRandom` and Framerate 0 |
| **Inward gather** | sphere host, `ShapeInOut = Inward`, `ShapeStyle = Surface`, Speed 13-19, Lifetime .2-.3, so they die just before the centre |
| **Cel smoke** | 11-16 · 4x4 OneShot, no blending · Drag 4-5 · Lifetime .55-1.5 · RotSpeed ±30 · dark ramp · ZOffset -1 to -2 |
| **Debris** | 6-14 · Drag 2-4 · Acceleration (0,-80,0) · RotSpeed ±300 · emitted upwards in a 45-70° cone, not in every direction |
| **Embers** | Rate 20-30 for 1 s · upwards · Speed 14-40 · Size .5-.7 → 0 |
| **Glint** | count 1 · Lifetime .07-.1 · LightEmission 1 · Brightness 4 · Size {0,1}{1,.35 in} |

`D` = the hero's half-width in studs. Write every size as a multiple of D and the whole effect scales from one number.

## 4. Spread, shapes and hosts

- `SpreadAngle (180, 180)` = every direction. `(25, 25)` = a cone. One axis at 360 = a disc.
- A perfect sphere of sparks looks like a computer made it. Use two or three cones with different counts, the largest along the attack.
- `Shape`, `ShapeStyle`, `ShapeInOut` and `ShapePartial` use the host **part's size**. Sphere and Cylinder don't work properly on an Attachment (D): use an invisible part (`box = Vector3` in the Kit).
- `LockedToPart` glues living particles to the host. On for auras, orbs and beam ends. Off for anything thrown.
- Bursts on a moving body: place the host once at the moment of the hit and leave it there. An explosion that slides after a knocked-back enemy looks wrong.

## 5. Flipbooks

- Layouts 2x2, 4x4, 8x8 or Custom up to 64 per side (S). A 4x4 at 1024 px gives 256 px a frame, plenty for hits.
- `OneShot` fits all frames into the lifetime and ignores Framerate (D). 16 frames over 0.27 s = a new drawing every frame at 60 fps.
- `Loop` + `FlipbookStartRandom` + Framerate 0 = **every particle picks one still**. Best way to give shards four shapes from one texture.
- `FlipbookBlendFrames`: false for cel art, true for soft smoke.
- Low-memory phones switch flipbooks off (D), so frame 1 must look right alone.
- Bake erosion into the last 30-40% of the sheet: thin ends vanish first.

## 6. Draw order

ZOffset first, then distance. Whole emitters are sorted, not single particles. Keep 0.2 studs between the cuts of a hero. ZOffset doesn't change size on screen.
Particles never draw in front of a Highlight (S).

## 7. Traps

- Emitting in the same moment as cloning can show nothing the first time. Preload on equip, and build the effect before its first frame: the Kit does both.
- Re-parenting an emitter wipes its living particles. Move the host's CFrame instead.
- A texture that touches its image border shows a straight cut edge. `vfx_tex.py check` catches it.
- `EditableImage` doesn't draw on emitters or beams (T).
- Lifetime maximum is 20 s. Speed 0 with a velocity orientation shows nothing.
- `LightInfluence` is 1 when inserted by hand in Studio, 0 from `Instance.new`. Set it.

## 8. New in December 2026

`AlphaErosion`, a second **Detail** texture and a **Warp** texture were announced on 4 December as a **Studio beta: they don't show in published games yet**. Wrap them in `pcall`. Until they ship, erosion is baked into the flipbook. `ParticleEmitter2D` (particles in UI) is fully released. Its Size is half the width, in pixels.
