# Beams, trails and meshes: the deep guide

(T) tested by us, (D) Roblox docs, (S) staff.

## 1. Which one?

| You need | Use |
|---|---|
| A ribbon from attacker to receiver, art-directed, freezable | **ribbon** (a Beam cut to a piece of a curve) |
| A pillar, laser, tether, lightning | **Beam** |
| A streak behind a weapon, foot or projectile that really moves | **Trail** |
| A slash, shell, dome, 3D ring seen from the side | **mesh part** |
| Any ring, flat, tilted or facing the camera | **`Kit.ring`**, see `rings.md` |
| Something that flies and must be followed by eye | **`Kit.comet`**, section 7 |

A Beam exists all at once and can be frozen and photographed. A Trail records motion once per frame, so it goes angular at low frame rates, can't be frozen, and has no ZOffset (D).

## 2. Beam geometry

A Beam is **one cubic curve** (D):
`P0 = A0` · `P1 = A0 + A0.RightVector × CurveSize0` · `P2 = A1 − A1.RightVector × CurveSize1` (note the **minus**) · `P3 = A1`.

- So both attachments' red axis should point **along the direction of travel**.
- Quarter circle: CurveSize = 0.5523 × radius. For an arc of angle q: `4/3 × tan(q/4) × r`. `Kit.helix` uses this for ribbons that climb a pillar.
- Segments: at least 20 for a curve, 1 only for a straight laser with no transparency curve. Colour and transparency can change only once per segment.
- `FaceCamera = true` for energy. False for flat blades and banners.

**Textures run along the image HEIGHT (T).** A strip that repeats must repeat from top to bottom. `vfx_tex.py strip` and `make` already turn theirs. If your ribbon texture runs across the beam, this is why.

## 3. Texture modes

| Mode | Meaning | Use |
|---|---|---|
| `Stretch` | repeats TextureLength times over the whole beam | pillars, lasers of fixed length |
| `Wrap` | one repeat every TextureLength **studs** | ribbons whose length changes. We use 9 |

`TextureSpeed` is repeats per second from A0 to A1; negative runs back. Give the layers of one beam **different speeds** (0.8, 1.5, 2.2) so they slide over each other: that is what makes it look alive.

**A Beam is drawn BLANK for a frame or two when it first appears or when its Texture is changed (T)**, even if the texture is preloaded: a solid slab across the screen. So: never swap a Texture mid-life (use two beams), and have every beam loaded before its moment. The Kit "parks" them as an invisible speck in front of the camera. Frozen photos never show this fault; only film from a running game does.

## 4. The travelling ribbon

The bit artists animate by hand is *which piece of the path is visible*. The Kit does it with two curves, head and tail, both 0..1 along the path:

```lua
{ kind = "ribbon", at = 0.9, dur = 0.36, path = { side = 3, up = 5 },           -- how far the arc bends
  head = { {0,0}, {0.62,1,"in"}, {1,1} },                                        -- rushes to the target, arrives at 62%
  tail = { {0,0}, {0.35,0.05}, {1,1,"io"} },                                     -- stays behind, then lets go
  drive = { Width0 = 0.05, Width1 = { {0,3}, {0.6,3}, {1,0,"in"} } } }           -- thin tail, wide head
```

- **Tapered:** Width0 near 0 (tail), Width1 full (head). A ribbon of constant width looks like tape.
- Three copies: dark (1.18x, Brightness 0, ZOffset -0.3, 0.04 s longer), lit, hot (pale, ends 0.03 s earlier).
- Two to five ribbons with different `side` and `up`, starting 0.05-0.25 s apart. **The hit starts when the first head arrives.**
- They end by the tail catching up, never by fading.

## 5. The pillar (see `examples/Skyfall.luau`, `layers_Skyfall.jpg`)

| Layer | Width | Notes |
|---|---|---|
| Glow | 4x core | `softbar`, additive, low |
| Black back | 2.2x | ragged `strands`, Brightness 0 |
| Body | 2x | same texture, saturated, other speed |
| Shoulder | 1.5x | pale blue, soft edge |
| White core | 1x | Brightness **1.5, not more**: past 2 the black bands in front turn grey (T) |
| Climbers | thin | 4-6 ribbons on `Kit.helix`, half of them black, in front |

Opens at 100-130% width on its first frame, settles in 0.3 s. Pulses ±8% while it lives. Closes with `in`: climbers go, ribbons unwind, the core narrows to a hairline in 0.15-0.25 s. **Change width, never opacity.** Emitters at the ends must be larger than the beam is wide, or you see its cut end.

## 6. Lightning

5-9 points on the line, each pushed sideways at random, a short straight beam between neighbours. New points every 0.03-0.05 s, whole life 0.1-0.2 s. Thin white copy over a wide coloured copy, plus a dark twin. Cheaper: one `web` drawing, re-emitted with a new rotation every 2-3 frames.

## 7. Beam plus trails: attacks the eye can follow

One ribbon alone is easy to lose. The eye follows **a bright head with several lines running into it**. `Kit.comet` builds that, all from one ramp:

| Part | Job | Timing |
|---|---|---|
| Head, redrawn every 0.055 s | the point to look at | exactly on the tip |
| Main ribbon: dark, lit, hot | mass and direction | dark lives longest, hot shortest |
| Two brush-stroke trails braided round it | three lines to one point; their crossing shows speed | 0.05-0.1 s longer than the ribbon |
| Shards shed on the way | speed | 0.14-0.32 s each |
| Thin after-line in the deep colour | the route stays readable after the hit | lets go last, from its start |

```lua
for _, l in Kit.comet{ n = "comet 1", at = BEAT.travel, dur = BEAT.hits - BEAT.travel, path = { side = 3, up = 5 }, w = 2.6, ramp = { WHITE, PALE, BODY, DEEP } } do table.insert(L, l) end
```

- It must **land on the exact frame of the hit**: `at + dur = BEAT.hits`.
- **Matching means:** same four ramp colours, same black outline, same drawing style as the star and the ring. A smooth neon trail next to an inked star looks pasted on.
- At most two comets at a time, on clearly different arcs. The rest are plain thin ribbons.
- Trails are thinner than the ribbon. If all lines are equally thick, nothing leads.
- **Tracking test:** hide the head in one still from the middle of the flight. Can you still say where it came from and where it is going? If not, lengthen the trails, not the glow.

## 8. Real Trails

Kit kind `trail`: `{ kind = "trail", at = 0, dur = 0.34, on = "from", limb = { "RightHand", "Right Arm" }, a = Vector3, b = Vector3, color =, hot =, life = 0.2 }`. It follows whatever the animation does, on R15 and R6. Use it on the striking hand, foot or blade and for auras on the move. Judge it on **film with a moving character**: standing still it shows nothing, by design.


- Attachments 1-4 studs apart; `WidthScale {0,1} → {1,0}` tapers the tail (D). `Lifetime 0.12-0.35`. `FaceCamera` on for energy, off for a blade.
- `MinLength 0.05-0.1`. `Enabled = false` lets it run out. `Clear()` before teleporting a pooled projectile, or it draws a line across the map.
- No ZOffset, so layer by using narrower attachments inside wider ones: wide dark, middle colour, narrow pale.
- Whip a slash: the trail on the blade for the path, and one `slash` crescent particle on the contact frame for the punch.

## 9. Meshes

- **Slash:** an arc strip mesh with its UVs running along the swing. Slide the texture along it in 0.12-0.2 s while it turns 60-120°. The leading edge is hard and pale, the trailing edge breaks up. Three copies: dark, body, highlight; the highlight is smaller and fades first.
- **Shell or dome:** 0.3 → 1 in 0.12 s, then thin out. Neon with some transparency ignores the map's light.
- **Pillar in 3D:** nested 16-sided tubes, normals flipped, white in the middle, colour, black outside at 1.25x, plus black streaks to hide the seam.
- `Texture` objects scroll with `OffsetStudsU/V`. Don't stack many UV-scaled Decals on one big part: each shades the whole surface (S).
- `Kit` kind `part` drives Size, Transparency, Color and CFrame by curve. Give your mesh as `template`.
- `Model:ScaleTo()` also scales emitters inside it (D).
