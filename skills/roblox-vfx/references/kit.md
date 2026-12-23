# The Kit: writing an effect as data

`runtime/VFXKit.luau` plays a list of layers on one clock. The same file runs in the game and in front of the camera tool, so what you approved is what players see. Read a finished example before writing one: `CrimsonSweep` (short), `VoidBarrage` (full), `Skyfall` (pillar), `PowerAura` (endless), `GoldenHatch` (cute reveal), `FrameStyles` (impact frames).

## File shape

```lua
return function(Kit, tex)
	local D = 6                                          -- half-width of the hero in studs. Every size is a multiple of it
	local BEAT = { flash = 0.03, ring = 0.06, smoke = 0.12 }
	local L = {}
	table.insert(L, { n = "hero body", kind = "burst", at = BEAT.flash, on = "to", count = 1,
		p = { tex = "star_body", Lifetime = 0.12, Rotation = 40, ZOffset = D * 0.9 + 0.2, Color = "5B2EFF", Brightness = 2.3, Size = { {0, D}, {0.3, D * .94}, {1, D * .42, "in"} } } })
	return { name = "MyEffect", tex = tex, layers = L, beat = BEAT, D = D }
end
```

## Layer fields

| Field | Meaning |
|---|---|
| `n` | name. Unique, readable: it labels the photos |
| `at`, `dur` | start and length in seconds. `math.huge` = endless |
| `on` | `"to"`, `"from"`, or leave out for `cf` |
| `along` | 0..1 on the line from → to |
| `offset` | Vector3 or CFrame. A CFrame also turns the host: that is how rings are tilted |
| `follow` | stay glued to a moving anchor |
| `box` | size of the invisible host part, for emitter shapes |
| `peek` | for `Eyes.panels`: when to photograph it (0..1 of its life) |

| Kind | Needs |
|---|---|
| `burst` | `count`, or `rate` + `dur`. `p` = any ParticleEmitter property |
| `ribbon` | `path = { side, up }` or `points = function(from, to)`, `head`, `tail`, `drive`, `p` = any Beam property |
| `beam` | `a`, `b` (Vector3 offsets), `drive`, `p` |
| `hoop` | one tone of a ring. Don't write it by hand: `Kit.ring{...}` returns the finished set (`rings.md`) |
| `trail` | `limb` or `ride`, `a`, `b`, `color`, `hot`, `life` |
| `part` | `p`, `drive = { Size, Transparency, Color, CFrame = function(u, t) }`, optional `template` mesh |
| `stamp` | `p = { tex, color, rot, w }`, `size`, `fade`, `z`. Flat drawing for impact frames |
| `iframe` | `frames = { { mode, d, tint, exposure } }` |
| `call` | `fn(ctx)`: sound, shake, `Kit.hitstop(ctx, 0.07)`. Not run in photos unless `always = true` |

Short forms: a number or `{ {time, value, ease, envelope}, ... }` for Size, Transparency, Squash · `{min, max}` for Lifetime, Speed, Rotation, RotSpeed · hex text or `{ {time, "hex"}, ... }` for Color.
**`Turn = { angle at birth, degrees per second }`** (plus = anticlockwise) replaces Rotation + RotSpeed on anything with a fixed Lifetime. Why: next page, `particle-emitters.md` section 2.
Defaults: LightInfluence 0, Speed 0, Transparency 0, Rotation random 0-360. **Give the hero a fixed Rotation**, or its layers won't line up.

**Sets.** `Kit.ring{...}` and `Kit.comet{...}` return several layers at once: `for _, l in Kit.ring{...} do table.insert(L, l) end`.
**`ride = { path =, head = }`** on a burst carries it along a ribbon's path.

## Playing

```lua
local fx = Kit.play(def, { from = part, to = part, chars = { a, b }, scale = 1, speed = 1, screen = true })
fx:SetSpeed(0)   fx:Finish()   fx:Stop()   fx.Done
Kit.preload(def)   Kit.hitstop(ctx, seconds, bodiesOnly)   Kit.helix(centre, radius, startAngle, arc, y0, y1)
```

`screen = false` leaves out impact frames (for onlookers). `scale` changes sizes, speeds, widths and offsets together.

## Repeating yourself is wrong

Three nearly equal layers (back, body, hot)? Write one helper that loops over the cuts, as every example does. A change of size, turn or curve then hits all cuts at once, and they can't drift apart.

## Without the Kit

If the game already has its own VFX system, keep the design and translate: one emitter per `burst`, `EmitCount` / `EmitDelay` attributes from `count` / `at`, and a Beam plus a per-frame update for ribbons. The Kit has no dependencies and is about 650 lines, so it is usually easier to drop it in.
