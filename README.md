# Roblox VFX Skill

**Anime-style VFX for Roblox, built with Claude or by hand.** Slashes, hits, barrages, beams, pillars, auras, reveals and impact frames.

<img src="docs/preview.jpg" alt="Six example effects: void barrage, crimson sweep, skyfall, power aura, golden hatch and an impact frame">

<sub>Photographed in Roblox Studio. Top: VoidBarrage, CrimsonSweep, Skyfall. Bottom: PowerAura, GoldenHatch, one of eight impact frames.</sub>

Most AI-made VFX looks bad because the AI never sees it. This skill makes Claude plan the timing, build the effect in layers, **photograph it frame by frame in Studio**, and fix what looks wrong before it shows you.

## What's inside

| | |
|---|---|
| **The skill** | A step-by-step workflow and 14 guides: timing, colour, curves, rings, beams, impact frames, textures |
| **VFXKit** | A Luau player for effects written as data. One clock, so you can slow, freeze or stop an effect. No dependencies |
| **VFXPlay** | Sends effects from the server to players, without making particles on the server |
| **VFXEyes** | Freezes effects in Studio so they can be photographed |
| **125 textures** | White, so you can tint them any colour |
| **6 examples** | Full effects to copy and change |
| **3 Python tools** | Photos and measuring, texture prompts, texture clean-up |

## Install for Claude Code

```
claude plugin marketplace add TwitchFizzyyyz/roblox-vfx-skill
claude plugin install roblox-vfx@roblox-vfx-skill
```

Or copy the folder `skills/roblox-vfx` to `~/.claude/skills/roblox-vfx`.

Then ask for an effect:

> Make a heavy ice slash with a finisher

> /roblox-vfx:roblox-vfx golden pet reveal cute

(If you copied the folder, the command is `/roblox-vfx`.)

**You need:**
- Roblox Studio, connected to Claude through the Roblox Studio MCP server
- Python 3 with the packages from `requirements.txt`: `pip install -r requirements.txt`
- Windows, for the photo tool (`vfx_eyes.py`). Everything else works on any system

Work in a **blank, unpublished place** while you design.

## Use it without Claude

1. Drag [`VFX.rbxm`](VFX.rbxm) into `ReplicatedStorage` in Studio. (Rojo users: the project file is `default.project.json`.)
2. Upload the textures your effect uses from [`assets/textures`](skills/roblox-vfx/assets/textures) as **Images**, not Decals.
3. Paste their ids into the `VFXTex` module, like `"rbxassetid://123"`. [Which textures does each example need?](docs/textures.md)
4. Play an effect from a LocalScript:

```lua
local VFX = game:GetService("ReplicatedStorage"):WaitForChild("VFX")
local Kit = require(VFX.VFXKit)
local slash = require(VFX.Examples.CrimsonSweep)(Kit, require(VFX.VFXTex))

Kit.preload(slash)
Kit.play(slash, { from = attackerRootPart, to = targetRootPart })
```

More: [writing an effect](skills/roblox-vfx/references/kit.md) · [putting an attack in your game](skills/roblox-vfx/references/attack-implementation.md) · [recipes](skills/roblox-vfx/references/recipes.md)

## Good to know

- **Flashing:** impact frames change the whole screen for about 0.1 seconds. The kit follows Roblox's Reduced Motion setting, and there are [safety rules](skills/roblox-vfx/references/impact-frames.md#10-how-often-and-safety). Offer a "Reduce flashes" setting in your game.
- **Not tested yet:** real phones and other low-end devices, and making textures through the Gemini API (`vfx_gen.py run`). Pasting the prompts into a chat does work.
- **Lighting** (sky, fog, time of day) isn't part of this.

## Licence and credits

[MIT](LICENSE), for the code, guides and textures. You can use them in commercial games. Many textures started as AI-generated drawings that were then cut and cleaned with the tools here.

The [reference library](skills/roblox-vfx/references/reference-library.md) links to the artists whose public breakdowns this was learned from. Their work belongs to them and isn't included.

Not affiliated with Roblox or Anthropic.
