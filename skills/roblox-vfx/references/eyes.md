# Your eyes: photograph, look, fix

**You can't judge an effect from its code.** Every effect is photographed frame by frame, looked at, and corrected before anyone sees it. Skipping this is the main reason AI effects look bad.

## 1. How it works

`VFXEyes` (in Studio) freezes the effect's clock at exact times. `vfx_eyes.py` (on the PC) photographs the Studio window each time a small coloured strip changes, so a photo always matches its time. Nothing is uploaded or published: textures are loaded from a local folder.

Needs: Windows, Roblox Studio with an open **blank, unpublished** place in Edit mode, the Roblox Studio MCP connection, Python with `numpy` and `opencv-python`. ffmpeg makes nicer videos if it is there.

## 2. The commands

Run from the skill folder. `$FX` is your working folder for this effect.

```bash
python scripts/vfx_eyes.py status                              # Studio windows with their pid, and: are the screens awake?
python scripts/vfx_eyes.py push runtime/VFXKit.luau runtime/VFXEyes.luau $FX/MyEffect.luau --tex $FX/tex     # prints the "load" line
python scripts/vfx_eyes.py watch --pid <PID> --out $FX/shots   # start FIRST and in the background, it ends by itself
```

Then in Studio through `execute_luau`, Edit mode:

```lua
local old = game.ServerStorage:FindFirstChild("VFXPush"); if old then old:Destroy() end
local F = game:GetObjects("rbxasset://vfxeyes/push_XXXXXXXX.rbxmx")[1]; F.Parent = game.ServerStorage     -- the line push printed
local Kit, Eyes, tex = require(F.VFXKit), require(F.VFXEyes), require(F.VFXTex)
local def = require(F.MyEffect)(Kit, tex)
return Eyes.shoot(Kit, def, { stage = "day", from = Vector3.new(-10,5,0), to = Vector3.new(10,5,0), times = { .03, .1, .15, .2, .3, .5 }, cam = { Vector3.new(0,8,28), Vector3.new(0,5,0), 60 } })
```

```bash
python scripts/vfx_eyes.py sheet $FX/shots --cols 5 --width 500 --out $FX/sheet.png      # then OPEN the picture with Read
python scripts/vfx_eyes.py measure $FX/shots
```

| Studio call | Gives |
|---|---|
| `Eyes.shoot` | the moments in `times` |
| `Eyes.panels` | every layer alone at its best moment. **The layer breakdown** |
| `Eyes.stack(Kit, def, { t, order })` | each layer alone, then building up one by one |
| `Eyes.film(Kit, def, { film = 0.25 })` | slow playback for `vfx_eyes.py film --slow 4 --out fx.mp4`: a real-time video, for judging motion |

Options: `stage` day, mid, dark · `markers = "spheres"` · `dummies = false` · `cam = {position, look at, fov}` · `scale`.

| Python | Use |
|---|---|
| `sheet --grey` | is there white, mid **and** black? |
| `sheet --thumb` | still readable at 5% size? |
| `video clip.mp4 --out ref` | turns a reference clip into frames, a sheet and a timing curve |
| `compare ref/curve.json shots/curve.json` | pass or fail against a reference. Only for a still camera on a similar map |

**When something is off:** no photos → `status` says the screens sleep (nudge the mouse), or `watch` was started too late. Old look after a change → you loaded the previous push line. `Studio is frozen` → an endless loop in your file.

## 3. The loop

1. **Grey pass.** Plain shapes, right timing, `markers = "spheres"`. Fix the rhythm first.
2. **Hero only.** Black back, body, fill, core. Day map. Not good alone? Everything else is wasted work.
3. **Add layers one at a time**, photographing after each. If a layer doesn't make it better, remove it.
4. **Full pass:** 8-12 moments, day and dark.
5. **Film it** and look at real speed.
6. Write down the **three worst faults**. Fix the biggest one first, one change at a time. Photograph again.
7. Stop when the gate below passes. Usually 3-6 rounds. After 6, change the drawing or the idea, not the numbers.

Look at the picture *before* you look at the numbers, and describe what you see as if you didn't know the code: "pink crescent, star lost in front of it". That sentence is the fault list.

## 4. Fault table

| You see | It is | Do |
|---|---|---|
| Soft blob, no shape | glow is the hero | add the black back and core, halve the glow |
| All white or pink-white | too much additive, or fill as large as the body | LightEmission 0, use the narrower `_heart` fill |
| Colour gone in daylight | additive layers on a bright sky | LightEmission 0, black back, a more saturated body |
| Looks thin and scratchy | no primary shape | one big drawing first, details later (our first aura failed like this) |
| Hero see-through on the body | surface fade | ZOffset 0.9 × Size (`fault_surface_fade.jpg`) |
| Star lost in front of a crescent | ZOffset too small for their sizes | the thing in front needs the higher ZOffset, count in studs |
| Needles fly sideways | wrong Rotation | -90 (`fault_shard_direction.jpg`) |
| Outline slides away from its drawing, first frame at the wrong angle | RotSpeed works backwards from the end | `Turn` instead (`rotation_test.jpg`) |
| Perfect wheel of spikes | even lengths and gaps | uneven drawing, longest along the attack |
| **A neat circle that grows and fades** | the generic ring | `Kit.ring` with a job, or delete it (`rings.md`, `assets/reference/rings.jpg`) |
| Ring looks like a scaled picture | radius, width and break-up share one curve | separate curves, arcs let go one after another |
| Ring outline stays black although you set a colour | Brightness 0 kills every colour | Brightness 1 with a dark colour (`ink` does it) |
| A solid slab or white disc flashes for one frame, only in the running game | a Beam appearing or changing its Texture | the Kit parks beams; without the Kit see `beams-trails-meshes.md`, section 3 |
| You lose the attack in flight | one thin beam, no head | `Kit.comet`: head, braided trails, after-line |
| Everything pops at once | same start times | stagger table in `timing.md` |
| Feels slow, floaty | long lifetimes, linear size | halve every lifetime, `out` ease |
| Shrinks after an impact frame | flipbook's first frames are drawn small | start Size larger so it is **bigger** than before the frame |
| Fades like a ghost | transparency fade | shrink, erode or narrow instead |
| Square edge visible | texture touches its border | `vfx_tex.py check` |
| Copies obviously repeat | one texture, one rotation | 2x2 sheet with random start, random rotation |
| Pieces don't belong together | different drawings or edges | one style key, cuts of one drawing |
| Fine at night, dead by day | only tested at night | three-map rule |

## 5. The quality gate: all must be yes

**Look**
- [ ] On the peak frame, one shape is clearly the hero
- [ ] Solid black **inside or behind** the bright shape
- [ ] Vivid colour covers more of the effect than white does
- [ ] White at most 13% of the effect's pixels after the first 3 frames, washed-out under 5% on a dark map
- [ ] Reads on day and dark, in grey, and at 5% size
- [ ] **No plain circle that grows and fades.** Every ring has a job and passes the list in `rings.md`. One generic ring = the whole gate fails
- [ ] Trails and beams share the ramp, outline and drawing style of the hero
- [ ] No square edges, no see-through hero, no wheel-shaped spikes

**Motion**
- [ ] Quiet before loud: a contraction, a gap or a blank frame before the hit
- [ ] No two layers share start, peak and end
- [ ] Hero at full size on its first frame, peak in the first quarter
- [ ] Everything that flies can be followed: a still from mid-flight shows where it came from and where it is going, and it lands on the hit frame
- [ ] Ends by shrinking, breaking up or narrowing. Dark and soft go last

**Next to the examples**
- [ ] Put your peak frame beside `example_VoidBarrage_daylight.jpg` or `example_Skyfall_timeline.jpg`. **Would it look out of place? Then it isn't finished.**

**Code**
- [ ] Played once in a **running** game (press Play in the blank place), first use included, and the film looked through frame by frame. Photos miss one-frame faults
- [ ] Impact frames within the safety rules · preload called · nothing left in workspace, Lighting restored

Say honestly which boxes you couldn't check. Never call an effect finished if you haven't seen it.
