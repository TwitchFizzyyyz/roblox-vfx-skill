# Rings: never a circle that grows and fades

The clearest sign of a lazy effect is one perfect circle, scaled up and faded out, pasted under everything. It has no weight, no hand in it, and it says nothing. Old versions of this guide recommended exactly that. Don't.

Pictures: `assets/reference/rings.jpg` (four styles through their life), `comet.jpg`.

## 1. Does this moment need a ring?

A ring must have a **job**. Write it in the layer table. No job, no ring: use shards, a crescent or dust.

| Job | Ring |
|---|---|
| How far did it reach? | flat on the floor, final radius = the real hit radius |
| Which way did it go? | stands **across** the line of fire, tilted, like a muzzle blast |
| When does it happen? | closes **inwards** and shuts on the exact frame (`close = true`) |
| Power that keeps going | an endless pulse (`every = 0.6`) at the feet |

One ring moment per beat. Not on every hit of a combo: keep it for the release and the finisher. Two rings together only with different jobs, sizes, styles and turning directions.

## 2. How it is built

Three uneven arcs that overlap at the tips, each a drawn brush stroke, so no part of the outline is a perfect circle. Three tones cut from the same drawing: outline, body, hot fill. A second, torn drawing for the break-up.

```lua
for _, l in Kit.ring{ n = "payoff ring", at = BEAT.payoff + 0.035, dur = 0.55, style = "shock", r = D * 2.1,
	ramp = { WHITE, PALE, BODY, DEEP }, on = "to", offset = CFrame.Angles(math.rad(24), 0, math.rad(-14)), z = 2, turn = 90 } do table.insert(L, l) end
```

| Style | Looks like | For |
|---|---|---|
| `shock` | swept, uneven blades | violent hits, energy, finishers |
| `brush` | clean calligraphy swirl | slashes, wind, magic, auras, countdowns |
| `petal` | round scallops | cute reveals, hatches. Give `ink` a dark warm colour instead of black |
| `splat` | clumps and drops | ground, water, ink, heavy landings |

`offset = CFrame.identity` lies flat on the floor (add `z = 5`); `CFrame.Angles` tilts it; `face = true` turns it to the camera. New drawings: `python scripts/vfx_tex.py stroke shock --seed 7 --out tex`.

## 3. Timing: five separate events

| Share of life | What happens |
|---|---|
| before | The hit is seen **first**. The ring starts 0.02-0.05 s later, so it reads as a result |
| 0-10% | Born at a third of its size and **at its fattest**: that is the force. Pale |
| 10-20% | Reaches 85% of its radius. The white fill goes at about 45% |
| 20-45% | Hangs, gets thinner, still turning |
| 45-100% | Tears, then the arcs let go **one after another**. The outline goes last |

- Radius, thickness, turning and break-up have **their own curves**. If they all move together it is a scaled picture again.
- **Opacity never changes.** It ends because there is nothing left of it.
- Lengths: hit 0.3-0.4 s, finisher 0.5-0.6, pillar or landing 0.7-0.8. Closing ring 0.24-0.34, and `at + dur` is the hit frame.

## 4. Check (photograph at 5, 15, 40, 65 and 90% of its life)

- [ ] Its job can be said in one sentence
- [ ] Not one of the five photos shows a full, even circle of constant thickness
- [ ] Photo 1 is thicker than photo 3
- [ ] Photos 4 and 5 show pieces, not a see-through ring
- [ ] Same colours and same kind of outline as the hero star
- [ ] A closing ring is shut on the hit frame, not one frame later
- [ ] Hide the ring: is something missing? If not, delete it
