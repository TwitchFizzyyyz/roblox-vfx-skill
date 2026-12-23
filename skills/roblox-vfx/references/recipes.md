# Recipes: which layers for which effect

Starting points, not finished designs. `D` = hero half-width in studs. Layer order is back to front, times are seconds after contact. Recipes marked ✔ exist as a tested file in `examples/`; the others are put together from the same tested parts but **haven't been built yet**, so photograph them carefully.

## Melee slash ✔ `CrimsonSweep`
glint at the weapon (.09) → **smear**: the crescent turned 55° and squashed, 1-2 frames → full crescent (back, body, heart) → contact star at the target → *cut* impact frame on finishers only → crescent breaks up (flipbook), thin wound line, shards along the swing, tilted ring.
Combo: alternate the swing direction, never the same angle twice, frame on the last hit only.

## Punch, kick, small hit
star (back, body, hot, ink) .10 · ring tilted towards the camera .25 · 7 shards · 1 small crescent. **Five layers, 0.35 s, no frame.** This is the effect players see most, so keep it short.

## Heavy barrage ✔ `VoidBarrage`
charge orb redrawn every .13 (glow, back, body, hot, ink) + inward flecks → glow contracts → release star at 2-4x → quiet gap with ribbons → 5 hits, .17 apart, each with a new turn, tilt and size → frame → payoff at 1.6x with crescents, ring, shards, crack, smoke.

## Projectile
**Head:** redrawn star or orb with a dark core, `follow` on the moving part. **Shell:** two crescents circling it. **Tail:** dark, body and pale trail of different lengths, plus flecks left behind. Speeds up along the path (`in`), curves slightly. Launch: muzzle ring facing the direction + short star. Arrival: hit recipe, shards along the flight direction. Nothing about it is a plain sphere.

## Beam, laser
0.2-0.5 s inward gather → blank → muzzle star larger than the beam is wide → beam at 130% width settling to 100% in .15 (glow, black back, body, shoulder, white core; three different TextureSpeeds) → two dark climbers spiralling round it → end burst re-emitted every .1 with a new turn → width to a hairline in .2, end sparks last.

## Meteor, pillar, ultimate ✔ `Skyfall`
sky charge with a web shell → fall, .3-.5, accelerating, tapered tail → contact burst and ring → second build-up .3-1.1 → frame hides the swap → pillar full size, climbers, ground ring, crack, debris upwards, smoke → climbers leave, core narrows, smoke and crack stay.

## Explosion
flash 1-2 frames → star (four tones) → two or three fire puffs from a flipbook, different sizes, pushed upwards → **dark smoke behind, starts .05 later and outlives the fire** → debris in an upward cone with gravity → ring on the ground → crack that cools from hot to black → embers for 1 s. Offset the centre: a perfectly round explosion looks fake.

## Aura, power-up ✔ `PowerAura`
**Big flames behind the body** (`_out` textures, `FacingCameraWorldUp`, ZOffset below the body), small ones in front of the feet, licks rising, a ground ring pulse every .6, a crescent accent every .8-.9, a lightning flicker now and then. Loops with uneven lengths. The face stays free. Normal, strong and max version: change height and accent rate, not only colour. Start with a burst, end with `fx:Finish()`.

## Hatch, reveal, reward ✔ `GoldenHatch`
anticipation: 2-3 pulses, each faster and stronger, rays growing behind → everything contracts → blank frame → burst in the rarity's colour: plump petals (`--look cute`), a **light** in the middle, a second copy in an accent colour half a petal further round → ring, confetti or small stars in an upward cone → slow rays behind the prize, the odd glint.
Rarity goes up through: silhouette (4 → 8 lobes), one extra beat, an extra accent colour, and only at the top one impact frame (*spot colour* or *dark room*). Friendly: rounder shapes, warm darks (deep violet or brown instead of black), no violence cues. The prize must never be covered after .3 s. A dark round centre with even petals reads as a sunflower: use the `_rim` cut and a glow instead of `_back`. Behind the prize: two `rays` sunbursts turning against each other, never a white glow ball (it goes grey as soon as it stands in front of a bright sky).

## Heal, buff
slow rise, soft ends (`io`), rounded shapes, plus or leaf shapes, a ring that climbs the body from feet to head in .6, small motes going up. No black star: use a deep green or teal as the dark value. Pulse under 60 a minute.

## Teleport, dash
**Out:** the body stretches into a vertical streak, ring closes *inwards*, 3-4 dark slabs stay a moment. **Path:** one thin ribbon, .12. **In:** reversed and bigger, dust at the feet. A cut line on the path if the dash does damage.

## Lightning strike
dim leader line .05 → main bolt with 3 redraws in .15 (dark twin, colour, white) → star at the ground, flat ring, web flicker, crack → smoke, glow outlasting the bolt.

## Ground slam
crack grows in 2 steps (70% → 100%), ring flat on the floor, dust pushed **outwards along the floor** (cone 80°, high Drag), rocks popping up and falling, second thin ring .06 later.

## Weather, world loops
Three depths: near (few, large, quick), middle, far (many, small, slow). An emitter box that follows the camera, never the whole map. Rain = `VelocityParallel` streaks plus splash rings on the ground; snow = slow, turning, sideways drift; leaves = 2x2 sheet with RotSpeed. Fog that is distance haze is lighting, not VFX.

## Status effects
Small, on the edge of the body, never covering the face: 1 loop emitter, 1 accent every .5-1 s. Burn = small `_out` flames at the feet and shoulders. Freeze = still crystals plus a slow mist. Poison = rounded bubbles. Stun = 3 stars circling the head.

## Changing the element

| Element | Hero silhouette | Motion | Dark value | Accent |
|---|---|---|---|---|
| Fire | flame tongues, curling | upwards, licks tear off | brown-black | yellow heart |
| Ice | straight facets, chipped | snaps to full, stands still, then shatters | deep navy | white glints |
| Lightning | forks, right angles | redrawn every 2-3 frames | violet-black | pale yellow |
| Void, dark | spikes *inwards*, black area larger | sucks in before it bursts | pure black | magenta |
| Water | rounded crests, drops | arcs with weight, falls back | deep teal | white foam |
| Wind | thin long crescents | sweeps, little colour, lots of ribbons | grey-green | leaves |
| Holy, gold | straight rays, stars | slow opening, hangs in the air | brown-gold | white |
| Blood, curse | splashes, drips, brush | sticks, runs, late fall | black-red | pure white cut |
| Nature | leaves, thorns, petals | grows along curves | dark green | pink or yellow |

Change **silhouette and motion first**, colour last. Recoloured lightning isn't ice.
