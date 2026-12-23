# Timing: never everything at once

Timing is decided **before** textures. Write the beat table first, play it with plain shapes, and only then draw.
(T) = tested in our engine runs, (R) = published by artists or measured in clips, (H) = house rule derived from both.

## 1. The shape of every effect

`anticipation → (empty beat) → climax → dissipation`. Three unequal lengths. Equal lengths are the most common beginner fault (R).

| Phase | What it does | Rules |
|---|---|---|
| **Anticipation** | Tells the eye where to look and that something is coming | Starts slow and sparse, ends fast and dense. Spawn intervals shorten, sizes shrink inwards. The last 2-8 frames **contract** |
| **Empty beat** | 1-2 blank frames, or a near-empty 0.1-0.6 s with one thin ribbon | The cheapest way to make a hit feel bigger |
| **Climax** | The only moment everything is on screen | Hero at full size on its first frame. Peak inside the first quarter of the burst's life (R) |
| **Dissipation** | Says it is over | Lower brightness, colour and contrast. Brightest and sharpest die first, darkest and softest last |

## 2. Budgets by weight (seconds)

| | Light hit | Heavy hit | Ultimate |
|---|---|---|---|
| Anticipation | 0-0.05 | 0.10-0.30 | charge 0.5-2.0, fall 0.25-0.5 |
| Contract + blank | 0-1 frame | 2-4 frames + 1 | 4-8 frames + 1-2 |
| Flash | 1-2 frames | 2-3 | 3-4, or an impact frame |
| Hit-stop | 0-0.03 | 0.05-0.08 | 0.10-0.15 |
| Hero shape | 0.08-0.13 | 0.13-0.22 | 0.2-0.4 |
| Crescents, core | 0.12-0.20 | 0.25-0.45 | 0.8-1.5 |
| Sparks, shards | 0.15-0.25 | 0.3-0.5 | 0.6-1.2 |
| Smoke, ground | 0.2-0.35 | 0.6-1.0 | 1.5-3.0 |
| **Everything after contact** | ≤ 0.4 | ≤ 1.1 | ≤ 3.5 |

Not sure? Halve every lifetime once and compare. The shorter version is nearly always better (R).

## 3. The stagger table (write one for every effect)

Every layer needs its own **start, peak and end**. If two layers share all three, change one or merge them (H). A heavy hit, in 60 fps frames after contact:

| Layer | Start | Peak | End |
|---|---|---|---|
| Glow contracts | -4 | -1 | -1 |
| Blank frame | -1 | | 0 |
| Flash, light | 0 | 0 | 2 |
| Black back | 0 | 2 | 16 |
| Hero star | 0 | 0 | 8 |
| Black core | 0 | 3 | 14 |
| Shards | 1 | 4 | 25 |
| Ring (starts 1-2 after the hit) | 2 | 10 | 20-34 |
| Crescents | 2-4 | 9 | 20 |
| Smoke | 5 | 20 | 55 |

- Gap between neighbouring starts: **1-3 frames** for a hit, **3-8** for an ultimate. Under one frame looks simultaneous.
- At least 70% of layers alive during the climax; at most 2 alive in the last third.
- The black layers live 10-25% longer than the light ones (T): the light goes, the shape stays a moment, and the eye keeps the picture.

## 4. Multi-hits

- Space hits 0.15-0.23 s apart. Faster than about 0.1 s blurs into one long noise.
- Every hit changes **four things**: silhouette, rotation, size, position. Keep the colour the same.
- Let the secondary layer of hit N overlap the hero of hit N+1. The heroes never overlap each other.
- Vary the sizes like a drum pattern: 1.0, 0.95, 1.12, 1.2, 1.25. Never the same twice, last one biggest.
- Then a rest, then the finisher.

## 5. Animate on twos

Anime holds a drawing for 2-3 frames and then **changes** it. In Roblox (T):
- Re-emit a new still every 0.12-0.15 s with another rotation and size instead of spinning one.
- Flipbooks: `FlipbookBlendFrames = false` for hits, blades, ink, cel smoke. True only for soft, realistic smoke.
- Mix rates: shards move smoothly, the hero star is held, smoke steps slowly. Everything at one rate looks like a machine.

## 6. Hit-stop

- Freeze both fighters **and** the effect's clock: `fx:SetSpeed(0)`, or 0.05-0.1 so it creeps. Then back to 1.
- The victim shakes more than the attacker; the shake starts big and settles (R).
- The camera kick starts when the freeze **ends**. A still picture reads faster than a shaking one.
- It must last at least as long as the impact frame, or the bodies seem to jump.
- Above about 0.5 s people find it annoying (R).

## 7. Loops: auras, weather, pickups

A loop has no climax, so give it rhythm: a steady bed, a pulse, and rare accents. Use lengths that don't divide into one another (0.55, 0.62, 0.8, 0.9 s) so it never visibly repeats. Danger pulses faster than a heartbeat, calm and healing slower than 60 a minute (R).

## 8. The beat table

Put it at the top of the effect file, so the whole thing can be retimed in one line:

```lua
local BEAT = { charge = 0, release = 0.86, travel = 0.90, hits = 1.24, gap = 0.17, frame = 2.16, payoff = 2.27 }
```

If damage must land on a beat, the **server** owns that number and both sides read the same table. See `attack-implementation.md`.
