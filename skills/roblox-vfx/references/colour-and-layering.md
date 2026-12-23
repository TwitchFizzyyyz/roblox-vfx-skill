# Colour and layering: a blinding core, vibrant colour, no white-out

(T) = tested in Studio by us. Look at `layers_VoidBarrage.jpg`, `property_test.jpg`, `example_VoidBarrage_daylight.jpg`.

## 1. The five-step colour ramp

Choose one hue. Build five steps. Never improvise colours per layer.

| Step | Share of the effect | Violet | Blue | Fire | Gold | Toxic | Blood |
|---|---|---|---|---|---|---|---|
| **White-hot**, tinted, not pure | 5-13% | FDEEFF | F5FEFF | FFF7E0 | FFFBEA | F4FFE0 | FFECEC |
| **Pale** | 10-15% | DDB4FF | BEDFFD | FFD27A | FFE48A | C8FF7A | FF9A9A |
| **Body**, the strongest colour | 40-60% | 5B2EFF | 2F5CFF | FF7A12 | FFB000 | 4FD40A | F01028 |
| **Deep**, shifted 10-25° in hue | 15-25% | 3A1FD0 | 1A34C0 | C23A00 | B45A00 | 0E7A2A | 8A0018 |
| **Black** or near-black tint | 10-25% | 140C3C / 000000 | 050B24 | 1C0600 | 241000 | 031A08 | 1A0004 |

- Violet and blue come from measured pictures. The other columns follow the same rules: check them by eye on first use.
- **Pure white only on the first frame**, then the tinted white. Pure white held for longer looks like a missing texture.
- One accent hue is allowed at under 5% of the area. `Skyfall`'s orange-red accent is the model.
- Over life, cool down: white → body → deep → black. `Color = { {0, WHITE}, {0.3, BODY}, {1, DEEP} }`.

## 2. How a bright core really works

You can't out-shine white. Brightness is **contrast**, so build it in this order:

1. Black star core in the middle, about 40% of the hero's width. Its points cut out between the flames.
2. Pale fill touching it. This edge is the highest contrast in the picture.
3. Saturated body round the fill.
4. Black outline round the body (`_back`, 1.05x).
5. Soft coloured halo **behind and outside**, never over the drawing.

A *white* core (pillars, beams, orbs that must feel hot) is the same trick inside out: narrow white, a pale shoulder, saturated body, black ragged edge, and **dark shapes crossing in front**.

## 3. Brightness and LightEmission, tested

| Setting | What it does |
|---|---|
| `Brightness = 0` | **Solid black** in any light. The clean way to make ink, outlines and cores (T) |
| `Brightness 1-2.5` | Multiplies the colour. Past about 1 the strongest channel is full and the others catch up, so it drifts to white. Give it a **more saturated** colour than you want to see: `5B2EFF × 2.3` shows as vivid violet (T) |
| `Brightness > 3` | Only for 1-3 frame glints and thin sparks |
| `LightEmission = 0` | Normal paint. **Default for every shape that carries colour** |
| `LightEmission = 1` | Adds light. In daylight our violet square turned pure white (`property_test.jpg`, second row, far right). Only for halos, glints and sparks, mostly in dark scenes |
| `LightEmission = 0.5` | Half see-through and pale. Rarely what you want |
| `LightEmission < 0` | Same as 0 (T). Old posts say it subtracts light; it doesn't |
| Black + LightEmission 1 | Invisible |
| `LightInfluence` | Always set to **0**, or night maps darken the effect. Studio inserts it as 1 |

**At most two additive layers over any one pixel.** Adding violet (.5, .2, 1) to itself: one layer 75% colour, two 55%, three 35%, five pure white. Over a bright sky, *one* is already at 10%.

## 4. The stack, back to front

| # | Layer | Blend | ZOffset | Size (hero = 1) |
|---|---|---|---|---|
| 1 | Wide halo | LE 1 or 0.4-0.6 | lift − 0.3 (−2 for a bed glow) | 1.25 |
| 2 | Dark smoke | LE 0, Brightness 0.8 | −1 to −2 | puffs 0.4-0.9 |
| 3 | **Black back** | Brightness 0 | lift | 1.05 |
| 4 | **Body** | LE 0, Brightness 2.3 | lift + 0.2 | 1.00 |
| 5 | **Hot fill** | LE 0, Brightness 1.6 | lift + 0.4 | 0.86 |
| 6 | **Black core** | Brightness 0 | lift + 0.6 | 0.95-1.35 of its own drawing |
| 7 | Crescents, rings (dark 1.07x, lit, hot) | LE 0 | +0.2 steps | 0.9-1.2 |
| 8 | Shards, sparks | LE 0-1 | +0.4 | small |
| 9 | Glint | LE 1 | front | 1-2 frames |
| 10 | Ground crack and ring | LE 0 | +5 | on the floor |

`lift = 0.9 × Size of the hero`. Reason: **Roblox fades particles that are near a solid surface** (`fault_surface_fade.jpg`). A burst centred on a body goes see-through where the body is. ZOffset pulls it towards the camera without changing its size on screen. Measured minimum: 0.65 × the particle's own Size (T). Flat drawings on the floor need about 5 studs.

Every bright moving layer gets a **dark twin**: the same drawing, Brightness 0, 5-20% bigger, a little behind, living a little longer. That alone fixes most "looks cheap in daylight" problems.

## 5. Making separate pieces look like one effect

- **One drawing, several cuts.** Body, fill, back and core come from the same picture with the same rotation, size curve and squash. Never stack three different star textures.
- **One hand.** Every texture in the set follows the same style key: two tones, needle tips, same edge hardness. One soft photo-like smoke among hard ink shapes breaks the picture.
- **Shared direction.** Shards, ribbon and the longest flame all point along attacker → receiver.
- **Sheets and stills together:** the still is the hero (sharp, 2-4 frames), the flipbook is what follows it. Start the flipbook **under** the still, 0.03 s later, so its soft first frame is hidden, and match its first-frame size to the hero's edge.
- **Overlap the handover.** The next layer is already on screen before the last one leaves. Only the planned empty beat is empty.
- **Same light.** Every layer uses the ramp. A ring in another blue than the star looks pasted on.

## 6. How many layers

Light hit 3-5, heavy 6-9, ultimate 10-14 with about 8 alive at once. Exactly **one** primary. Test: hide a layer; if nobody notices at full speed, delete it.

## 7. The three-map rule

Photograph on dark, dusk and day (`stage = "dark" | "mid" | "day"`). If it dies in daylight: more black back, less LightEmission, a more saturated body. If it glares at night: lower Brightness, smaller fill, never a bigger black core alone.
