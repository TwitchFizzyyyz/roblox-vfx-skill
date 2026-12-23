"""Strict texture prompts for one effect, and (optionally) the Gemini call that runs them.

  python vfx_gen.py roles                                  list the texture roles
  python vfx_gen.py prompt star_burst crescent             print the finished prompts (paste into ChatGPT or Gemini)
  python vfx_gen.py chat star_burst crescent smoke         the same, worded for ONE ChatGPT or Gemini chat: the first image becomes the style key
  python vfx_gen.py run star_burst --out gen --key gen/style_key.png   generate with Gemini (needs GEMINI_API_KEY)

  --look cute   plump, rounded, friendly drawings (hatches, rewards, heals). Default: anime, sharp and spiky. Never mix the two in one set.
  --subject "ice, sharp faceted crystal"  bends every shape towards one element. --style FILE replaces the whole STYLE text.

Every prompt = STYLE (same words for the whole set) + ROLE (this one shape) + TECH (background, padding, bans).
Changing only the ROLE part is what keeps a set looking like one artist drew it.
The key is read from the environment and never printed. Each image costs the key's owner money: ask before large runs.
"""
import argparse, base64, json, os, pathlib, sys, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor

STYLE = ("Hand-drawn Japanese anime action-effect art, the look of a fighting-game hit spark drawn by a sakuga effects "
         "animator. Two flat tones only: pure white (#FFFFFF) for the body and one mid grey (#8C8C8C) as a single "
         "cel-shaded step on the outer tips and trailing edges. The border between the tones is hard. Edges are "
         "razor-sharp and tapered: every stroke starts thick and ends in a needle point. Shapes are asymmetric, with a "
         "clear mix of big, medium and small; no two are the same length or evenly spaced. Greyscale only.")
CUTE = ("Hand-drawn cartoon reward-effect art, the look of the prize burst in a polished, cheerful mobile game. Two flat tones "
        "only: pure white (#FFFFFF) for the body and one mid grey (#8C8C8C) as a single cel-shaded step on the outer tips and "
        "undersides. The border between the tones is hard. Every shape is plump and friendly: thick soft shoulders, smooth curves, "
        "tips that are rounded like a petal or a drop, never sharp needles or splinters. Edges are clean and crisp. Shapes are "
        "slightly uneven, a clear mix of big, medium and small. Greyscale only.")
LOOKS = {"anime": STYLE, "cute": CUTE}
TECH = ("Technical rules, all mandatory: square 1:1 image. The background is one perfectly flat pure black (#000000) with "
        "no gradient, no vignette, no stars, no texture. The artwork is centred and fully inside the frame with at least "
        "{pad} percent empty black margin on every side; nothing touches or is cut by the border. No glow, no blur, no "
        "bloom, no soft haze, no colour, no 3D render, no paper grain, no text, no numbers, no watermark, no frame, no "
        "scenery, no character.")
EDGE = TECH.replace("The artwork is centred and fully inside the frame with at least {pad} percent empty black margin on every side; nothing touches or is cut by the border.",
                    "The shape runs off the left and right borders on purpose; nothing touches the top or bottom border.")
SHEET = ("Layout: an invisible {n}x{n} grid of equal square cells. Exactly one drawing per cell, centred in its cell, "
         "filling about 75 percent of it, with clear black space between neighbours. Do not draw grid lines. ")

ROLES = {  # name: (padding, grid, text)
 "star_burst": (8, 1, "One radial impact burst seen from the front. Seven to nine thick flame-like lobes explode outward from "
    "the centre, each lobe made of many needle spikes; the longest lobe is about twice the shortest. In the middle is a "
    "solid pure black star-shaped hole, about 30 percent of the image width, whose own sharp points cut outward between the lobes."),
 "spike_core": (8, 1, "One dense radial ring of splintered energy seen from the front, like iron filings pulled round a magnet. "
    "Hundreds of thin tapered slivers point outward from a ragged pure black circular hole that is about 45 percent of the "
    "image width. Slivers clump into about six uneven groups with gaps between them; a few long ones break away from the ring."),
 "shards": (4, 2, "Four different flying energy shards, one per cell, each pointing straight up: a long thin needle; a fat "
    "teardrop sliver with a split tail; a slightly curved blade; a broken sliver with two small flecks beside it."),
 "crescent": (4, 2, "Four different liquid crescent slashes, one per cell, each an arc covering about 150 degrees of the same "
    "circle and opening to the right. Each is thick in the middle and tapers to needle tips at both ends, with a ragged, "
    "splashing inner edge and one or two droplets torn off. Vary thickness and tearing between the four."),
 "smoke": (4, 4, "Sixteen frames of ONE cartoon smoke puff, read left to right then top to bottom. Frame 1 is a small tight "
    "ball. By frame 5 it is a full billowing puff of four or five round lobes. From frame 8 holes open inside it. By frame 16 "
    "only a few thin curled wisps remain. Same centre point in every cell. The puff is drawn with white lobes and flat "
    "mid-grey shadow shapes."),
 "lightning_web": (8, 1, "One sphere of electricity seen from the front: a few thick bright trunks fork from a point below the "
    "centre and branch into ever thinner jagged veins that wrap round an invisible ball. Outer veins are broken into dashes. "
    "Trunks are pure white, the thinnest veins mid grey. Large black gaps between the branches."),
 "ground_crack": (6, 1, "One ground impact scar seen straight from above: five to seven jagged forked cracks run outward from a "
    "small shattered centre, thick near the middle and needle-thin at the ends, with a few loose chips."),
 "energy_ribbon": (0, 1, "One horizontal energy ribbon that runs unbroken from the exact left edge to the exact right edge at constant "
    "height: five or six long flowing strands that twist round each other like brush strokes, thick in the middle, thin and broken "
    "on the outside. The strands leave the right edge at the same heights at which they enter the left edge, so the strip repeats. "
    "The top 30 percent and the bottom 30 percent of the image are empty black."),
 "slash": (4, 1, "One sword-slash crescent covering about 160 degrees, opening to the lower left. The leading (outer) edge is one clean "
    "unbroken curve; the head is the widest part and the tail thins to a needle. The inner edge breaks into five to eight long "
    "trailing wisps that all follow the same curve."),
 "flame_tongues": (4, 2, "Four different anime flame tongues, one per cell, each rising straight up from a wide base to two or three "
    "curling points, with one or two detached licks above it."),
 "debris": (4, 2, "Four different clusters of broken rock, one per cell: angular chunks with flat facets, one big, two medium and a few "
    "small pieces in each, lit faces white and shadow faces mid grey."),
 "reward_burst": (8, 1, "One radial reward burst seen from the front, like a toy firework crossed with a cartoon flower: eight plump petal-shaped "
    "rays leave the centre, alternating long and short, the longest about 1.6 times the shortest, each swelling in the middle and ending in a "
    "rounded tip. Between them float six to eight small detached drops. In the middle is a clean pure black round hole, about 28 percent of the image width."),
 "reward_bits": (4, 2, "Four different little celebration shapes, one per cell: a chubby five-pointed star with rounded points; a four-pointed "
    "twinkle with curved-in sides; a plump round-cornered gem with two facets; a short curled ribbon."),
 "ink_splash": (3, 1, "One explosive ink splash for a manga impact frame: a heavy solid mass left of centre that bursts to the "
    "right in long directional spikes, with brush-dry streaks and flung droplets. Strong left-to-right direction."),
}

def prompt(role, style=STYLE, extra=""):
    pad, n, text = ROLES[role]
    return " ".join(x for x in (style, "Draw exactly this: " + text, extra, SHEET.format(n=n) if n > 1 else "", (TECH if pad else EDGE).format(pad=pad)) if x).strip()

CHAT_FIRST = ("This is a production job for a set of game-effect textures that must look as if one artist drew them in one sitting. "
              "I will ask for them one at a time. Reply with one image only, no commentary. The first image is the STYLE KEY for all the others. ")
CHAT_NEXT = ("Next texture of the same set. Match the first image of this chat (the STYLE KEY) exactly in line quality, edge sharpness, tone count "
             "and rhythm, but not in shape. The same rules apply: ")

def gemini(text, out, refs, model):
    key = os.environ.get("GEMINI_API_KEY")
    if not key: sys.exit("GEMINI_API_KEY is not set. Use 'prompt' and paste the text into ChatGPT or Gemini instead.")
    parts = [{"inlineData": {"mimeType": "image/png" if str(r).lower().endswith("png") else "image/jpeg",
              "data": base64.b64encode(pathlib.Path(r).read_bytes()).decode()}} for r in refs]
    if refs: text = ("The attached image is the STYLE KEY. Copy its line quality, edge sharpness, tone count and rhythm "
                     "exactly. Do not copy its shape. ") + text
    body = {"contents": [{"parts": parts + [{"text": text}]}],
            "generationConfig": {"responseModalities": ["IMAGE"], "imageConfig": {"aspectRatio": "1:1", "imageSize": "2K"}}}
    req = urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        json.dumps(body).encode(), {"Content-Type": "application/json", "x-goog-api-key": key})
    try: res = json.load(urllib.request.urlopen(req, timeout=170))
    except urllib.error.HTTPError as e: return f"{out.name}: HTTP {e.code} {e.read()[:300].decode(errors='replace')}"
    for p in res.get("candidates", [{}])[0].get("content", {}).get("parts", []):
        if "inlineData" in p:
            ext = ".jpg" if "jpeg" in p["inlineData"].get("mimeType", "") else ".png"
            out.with_suffix(ext).write_bytes(base64.b64decode(p["inlineData"]["data"])); return f"{out.with_suffix(ext)}: ok"
    return f"{out.name}: no image returned ({res.get('candidates', [{}])[0].get('finishReason')})"

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("cmd", choices=["roles", "prompt", "chat", "run"]); a.add_argument("role", nargs="*")
    a.add_argument("--style"); a.add_argument("--look", choices=list(LOOKS), default="anime"); a.add_argument("--subject", default=""); a.add_argument("--extra", default=""); a.add_argument("--out", default="gen"); a.add_argument("--key", nargs="*", default=[])
    a.add_argument("--model", default=os.environ.get("GEMINI_IMAGE_MODEL", "gemini-nano-banana-3")); a.add_argument("--tag", default="")
    o = a.parse_args(); style = pathlib.Path(o.style).read_text(encoding="utf-8").strip() if o.style else LOOKS[o.look]
    if o.subject: o.extra = (f"The energy is {o.subject}: let that change the character of the edges and tips, not the layout. " + o.extra).strip()
    if o.cmd == "roles":
        for k, (p, n, t) in ROLES.items(): print(f"{k:14} {'sheet %dx%d' % (n, n) if n > 1 else 'single':10} {t[:90]}...")
        sys.exit()
    bad = [r for r in o.role if r not in ROLES]
    if bad or not o.role: sys.exit(f"unknown or missing role {bad}; run: vfx_gen.py roles")
    if o.cmd == "prompt":
        for r in o.role: print(f"### {r}\n{prompt(r, style, o.extra)}\n")
    elif o.cmd == "chat":
        for i, r in enumerate(o.role): print(f"### message {i + 1}: {r}\n{CHAT_NEXT if i else CHAT_FIRST}{prompt(r, style, o.extra)}\n")
    else:
        d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
        def go(r):
            p = prompt(r, style, o.extra); (d / f"{r}{o.tag}.prompt.txt").write_text(p, encoding="utf-8")
            return gemini(p, d / f"{r}{o.tag}.png", o.key, o.model)
        with ThreadPoolExecutor(4) as ex:
            for line in ex.map(go, o.role): print(line)
