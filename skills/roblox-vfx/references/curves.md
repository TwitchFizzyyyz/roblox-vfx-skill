# Curves: NumberSequence, envelope, size, squash, speed

(T) = tested by us in Studio 0.751, December 2026. (D) = Roblox docs. The test picture is `assets/reference/property_test.jpg`.

## 1. What a NumberSequence is

A line through 2-20 points: `NumberSequenceKeypoint.new(time 0..1, value, envelope)`. The first must be at time 0, the last at time 1 (D). Roblox joins points with **straight lines**, so a smooth curve has to be faked with several points. `Kit.seq` does that: write few points with an ease, it bakes up to 20.

```lua
Size = { {0, 6}, {0.3, 5.6}, {1, 2.5, "in"} }          -- {time, value, ease into this point, envelope}
```

| Ease | Move | Use for |
|---|---|---|
| `out` | fast, then settles | rings, bursts, anything thrown |
| `outx` | violent snap | shockwave, spike length |
| `in` | slow, then rushes | shrinking away, charge, shutdown |
| `io` | soft both ends | ribbons' tails, floaty things |
| `back` | overshoots and returns | pop-ups, rewards, one hero layer at most |
| `hold` | jumps | on/off flicker, stepped cel animation |
| `lin` | constant | almost never on a main layer |

In the Studio NumberSequence editor: click the line to add a point, drag it, and drag the pink lines above or below it for the envelope. The time box takes exact values. The Size graph is capped in the editor but scripts can set more.

**A two-point linear curve on a main layer is a fail.** So is a hard step made of two points at the same time: keep them 0.001 apart.

## 2. Envelope

The envelope is ± randomness round the value. Each particle rolls a new number **at every keypoint**, once, when it is born (D). So:

- **Same shape, different scale:** give every point an envelope that is the same *percentage* of its value: `{0, .5, _, .15} {.3, 2, _, .6} {1, 0}`.
- **Wobbly, each one different:** a large envelope on the middle points only.
- **Never above the value** (size would go below 0). `Kit.seq` clamps it.
- **Hero layers: envelope 0.** The hero is a drawing, not a dice roll. Sparks, shards, smoke and debris: 30-50%.
- For clearly separate big, medium and small groups, use two or three emitters. An envelope gives an even spread, which looks like noise.

## 3. Size

- **Size N draws a square 2N studs across** (T). A particle of Size 6 is 12 studs wide, before the empty border of the texture.
- Whatever is thrown out must reach **80% of its size by 20% of its life**. A straight line gives 20%, so this catches it at once.

| Feel | Size keys (× final) | Life |
|---|---|---|
| **Flash, hero star** | {0, 1} {0.3, .94} {1, .42 in} | 0.10-0.22 s |
| **Redrawn orb** | {0, .88} {0.4, 1 out} {1, .93} | 0.15 s, re-emitted |
| **Ring** (`Kit.ring`: radius, width and break-up are three curves) | radius {0,.34}{.2,.86 out}{1,1.04 out} · width {0,.75}{.09,1 out}{.45,.7 io}{1,.42} · open {0,1}{.5,1}{1,0 io} | 0.35-0.8 s |
| **Crescent** | {0, .5} {0.35, .87 out} {1, 1} | 0.25-0.5 s |
| **Shard, spark** | {0, .4} {0.12, 1 out} {1, 0 in} | 0.15-0.75 s |
| **Smoke** | {0, .55} {0.3, .88 out} {1, 1} | 0.5-1.5 s |
| **Contract (end of a charge)** | {0, 1} {0.5, .88} {0.9, .27} {1, 0} | 0.05-0.15 s |
| **Pop with overshoot** | {0, .4} {0.08, 1.12} {0.2, .97} {1, 1} | UI, rewards |

Smoke must never start at 0, and a flash must never grow.

## 4. Transparency

0 = solid, 1 = invisible. Main shapes stay **fully solid for the first 60-80% of life**, then go fast: `{0,0} {0.8,0} {1,1}`. Fading from birth makes everything look weak. Better still, don't fade: shrink it, erode it with a flipbook, or narrow it.

## 5. Squash, exactly

Measured (T): with Squash **s**, the drawing becomes **(1 + |s|) times longer one way and (1 + |s|) times thinner the other**.

| Squash | Width | Height | Looks like |
|---|---|---|---|
| 0 | 1 | 1 | the drawing |
| 1 | ÷2 | ×2 | 4:1 sliver |
| 2 | ÷3 | ×3 | 9:1 needle |
| 3 | ÷4 | ×4 | 16:1 line |
| -1 | ×2 | ÷2 | 1:4 flattened |

- The area stays the same, so a squashed needle looks smaller than its Size says. Raise Size by about 30%.
- **Speed smear:** `{0, 2} {0.4, 1.2} {1, .4}` on shards. Stretched while fast, rounder as it slows.
- **Impact squash:** hero star `0.25, -0.12, -0.2` on different hits. Small numbers change the silhouette without another drawing.
- **Landing puff:** `{0, -1} {0.3, -0.3} {1, 0}` spreads flat, then rises.
- The stretch follows the drawing's own height. With VelocityParallel, turn the drawing first: see `particle-emitters.md`.

## 6. Speed and Drag, exactly

Drag = how many times per second the speed halves. Measured to within 9% of the formula (T):

`total distance ≈ 1.44 × Speed ÷ Drag` · distance after t: `1.44 × Speed ÷ Drag × (1 − 0.5^(Drag × t))`

| Want | Speed | Drag | Travels |
|---|---|---|---|
| Violent burst that hangs | 60-120 | 9-12 | 7-19 studs |
| Shards of a D = 6 hit | 42-90 | 9 | 7-14 |
| Debris with weight | 40-90 | 2-4, Acceleration (0, -80, 0) | 15-40, falls |
| Smoke rolling out | 12-36 | 4-5 | 4-13 |
| Flat ring that must not move | 0.005 | 0 | 0 |

(Some guides say Speed ÷ Drag. That is 30% short.) High speed **plus** high drag is the anime look: most of the travel happens in the first few frames, then it hangs.

## 7. What can change while particles are alive

Colour, Size, Transparency, LightEmission, Brightness, Acceleration, ZOffset and TimeScale act on living particles. Speed, Lifetime, Rotation, RotSpeed, Rate and Spread only affect new ones (D). TweenService cannot tween a NumberSequence or ColorSequence: step it per frame, or let the player do it with `drive`.
