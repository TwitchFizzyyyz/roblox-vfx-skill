# Textures and sprite sheets: strict prompts, one style, clean files

The drawing is 70% of the result. A perfect particle setup with a soft generic star looks generic.
(T) = tested by us, (D) = vendor or Roblox docs.

## 1. Who makes what

| Texture | Made by | Why |
|---|---|---|
| Star, core, crescent, slash, flames, shards, smoke, crack, lightning web, ink splash, debris, energy ribbon | **ChatGPT or Gemini** | needs an artist's hand |
| **Ring arcs** (shock, brush, petal, splat) | **`vfx_tex.py stroke`** | drawn as brush strokes with torn versions for the break-up. There is no plain circle in the library on purpose |
| Glow, streak, flare, speed lines, sunburst rays, beam cores, noise, dust, thin cut | **`vfx_tex.py make`** | must be exactly centred, exactly black, and tile perfectly. AI can't promise that |
| One-shot flipbook of a burst or slash | **one still + `vfx_tex.py flip`** | every frame lines up by construction |
| Smoke or fire whose shape really changes | AI sheet 4x4, then `cells --sequence` | motion no filter can fake |

First look in `assets/textures` (`texture_library.jpg`): about 125 files made for this skill, white, ready to tint. **Reuse the set** unless the effect needs its own silhouette. Ice, water, leaves and ink each deserve a new hero drawing.

## 2. How a prompt is built

```
STYLE   the same words for every texture in the game      two flat tones, needle tips, uneven, greyscale
ROLE    this one shape                                    "One radial impact burst... seven to nine thick flame-like lobes..."
TECH    background, margins, bans                         flat #000000, 9% margin, no glow, no blur, no text
```

`python scripts/vfx_gen.py roles` lists the 14 roles; `prompt star_burst slash` prints finished prompts. **Never write a texture prompt from scratch and never shorten these.** Change only:

- `--look cute`: plump and rounded instead of sharp and spiky, with the roles `reward_burst` and `reward_bits`. For hatches, rewards, heals. **One look per set, never mixed**: `--subject` can't turn a spiky drawing into a cute one, because the style text demands needle tips.
- `--subject "ice, sharp faceted crystal with chipped edges"`: bends every role towards one element.
- `--extra "the longest lobe points to the upper right"`: one more demand.
- `--style my_style.txt`: replaces the whole STYLE part when the *game* has another look. Then use it for the entire set.

Why each rule is there:

| Rule | Reason |
|---|---|
| **White and grey on black, no colour** | One texture serves every colour. The tone split becomes separate layers. Colour in the drawing fights the tint |
| **Exactly two tones, hard border** | the tool cuts "body" and "hot" along that border |
| **No glow, no blur** | glow is its own layer. Baked-in glow becomes a grey square |
| **Solid black centre** (star, core) | becomes the black core |
| **Margin** | a shape touching the edge shows a straight cut in the game |
| **"Asymmetric, no two the same length"** | AI drifts to perfect wheels. Say it in the prompt *and* check it |
| **Black background, not transparent** | brightness → alpha is exact. Model-made transparency is patchy, and chat apps sometimes paint a checkerboard |

## 3. Generating a set that looks like one artist

**In ChatGPT or Gemini chat (tested in ChatGPT, best quality):**
1. `python scripts/vfx_gen.py chat star_burst crescent shards smoke --subject "..."` prints one message per texture.
2. One chat for the whole set. The **first image is the style key**: don't continue until it is right. Every later message says "same hand, same line, same two tones as the first image".
3. One image per message. Two to four variants of the hero, then pick.
4. Look at it next to the key. Wrong style → "Redraw it. Same subject, but match the first image exactly: two flat tones, hard border, needle tips." Don't patch, redraw.
5. Download the original file, not a screenshot.

Drive the browser the user prefers. If a page asks for a login, the user does that.

**By API:** `python scripts/vfx_gen.py run star_burst crescent --key style_key.png --out gen` uses Gemini (`GEMINI_API_KEY`, default model `gemini-nano-banana-3`) and sends the key picture along each time. Every image costs money: ask before more than a few. This route is **written but not proven** yet; the chat route is.

**Accept or reject, before any cleaning:** background really black? · two tones? · nothing touches the border? · uneven? · one clear silhouette at thumbnail size? · same hand as the key? One "no" = redraw.

## 4. From drawing to layers

```bash
python scripts/vfx_tex.py layers gen/star.png --name star --out tex
```

| File | Is | Use as |
|---|---|---|
| `star_back` | silhouette, slightly fatter, centre filled | black outline behind, impact-frame ink |
| `star_body` | whole silhouette | the saturated colour |
| `star_hot` | only the white part | pale fill |
| `star_heart` | only the middle of the thick parts | narrower fill, when `_hot` would drown the colour |
| `star_rim` | outline with the centre left open | rewards and heals: put a light in the middle, not a black star |
| `star_ink` | the black centre | black core |
| `star_cel` | body with the grey step | one-emitter version |
| `star_out` | black outline, dark, body and hot in **one** picture | anything emitted in numbers or at random: flames, smoke, shards |

All cuts share the same frame and centre, so with equal Size, Rotation and Squash they match to the pixel.

**Paint the ramp into it:** `python scripts/vfx_tex.py grad tex/flame2x2_out.png --ramp "000000,3A0E00,D04400,FF9A1E,FFF3C0"`. One particle then shows black, deep, body and hot at once (`example_PowerAura.jpg`). Use Color white, Brightness about 1.15. You lose free recolouring, so keep the white version too.

Other commands: `cells sheet.png --grid 2` re-centres each cell of a sheet · `strip ribbon.png` makes a beam texture that repeats · `--about 0.95,0.5` sets the turning point of a crescent · `check tex` · `show tex`.

**`check` must say "all clean"** before anything goes into Studio: alpha present, border empty, cell gutters empty, no ghost pixels, no dark fringe, size 512 or 1024.

## 5. Flipbooks

- `flip star.png --name starflip` → 16 frames: most of the growth in the first five, then the **thin ends are eaten first** and the last frame is empty. `--heart` for the narrow fill. Play it OneShot, no blending.
- The first frames are drawn small (62%). If it takes over from a still, start the particle's Size larger so the picture doesn't jump.
- AI sheets: ask for 2x2 or 4x4, never more. Models miscount and repeat poses. Check that frame 1 is small, the size rises early, and frame 16 is nearly nothing.
- **2x2 of four different drawings** with random start is the cheapest variety there is: shards, flames, debris, crescents.
- 4x4 at 1024 px = 256 px a frame. For something filling half the screen use a still.

## 6. Making sheets and stills blend

| Match | How |
|---|---|
| **Edge hardness in studs** | `edge px × 2 × Size / texture px`. A 256 px frame next to a 512 px still at the same size looks twice as soft. Give the big one the higher resolution |
| **Tones** | same style key, same ramp |
| **Rotation, Size, Squash** | identical curves on paired emitters. Random rotation on only one of them exposes the join |
| **Handover** | the new layer is fully there *before* the old one leaves. Two see-through layers at half strength give 75%, a visible dip |
| **Start** | the 2-4 frame hero covers the sheet's first frames |
| **End** | erosion in the sheet, not a transparency fade |
| **Best join of all** | make the sheet *from* the still (`flip`) |

`FlipbookBlendFrames`: on for soft smoke, off for anything with hard edges, or fast shapes ghost.

## 7. Getting them into the game

1. While designing: **nothing is uploaded.** `vfx_eyes.py push` lets Studio load them from a local folder.
2. When the look is approved, **ask the user before uploading**: it goes to their Roblox account and through moderation. List the files. Only those the effect uses.
3. Upload as an **Image**, not a Decal: a Decal id is a wrapper and stays blank in a particle (D). Roblox Studio's `upload_image` or the Asset Manager both work.
4. An uploaded image can't be replaced: every correction is a new id. So finish first.
5. Keep one module per game, `VFXTex`, `return { star_body = "rbxassetid://123", ... }`. Same keys as the file names, so the effect file doesn't change at all.
6. Uploading the same picture twice loads it twice. Look in `VFXTex` first.
7. No text, numbers, barcodes or skin-like shapes: moderation.

Free packs with a clear licence are in `reference-library.md`. They need the same hard threshold and tint, or they won't match.
