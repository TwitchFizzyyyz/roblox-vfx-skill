# Putting an attack into the game so it runs smoothly

(T) = tested live in Studio by us, (D) = Roblox docs, (H) = house rule.

## 1. Two spheres: attacker and receiver

Artists block out an attack with two plain balls, and so should you. Left is the attacker, right is the receiver.

| Anchor | What hangs on it | Behaviour |
|---|---|---|
| `from` (attacker) | charge orb, gather, release star, muzzle ring | **Follows** the hand while charging (`follow = true`) |
| the line between | ribbons, projectile, slash | Aimed once when it starts |
| `to` (receiver) | star, crescents, shards, ring, impact frame, crack | **Placed once at the moment of the hit, then stays.** A burst that slides after a flying enemy looks wrong |

An anchor can be a `Vector3`, a part or an attachment. A layer reads its anchor **when it starts**, so an enemy who keeps running is still hit in the middle: 1.5 studs off centre at running speed in our test (T).

Design with spheres first: `Eyes.shoot(..., { markers = "spheres" })`. Only later try bodies.

**Best anchors on a rig:** `RightHand` or a `RightGripAttachment` for charges, `HumanoidRootPart` for the receiver, a ray down from the receiver for ground cracks (never assume the floor height).

## 2. Who does what

| | Server | Attacker's screen | Other screens |
|---|---|---|---|
| Decides the hit and damage | **yes** | no | no |
| Makes particles | **never** | yes | yes |
| Starts the effect | sends one small message | at the button press | when the message arrives |
| Impact frame, shake, hit-stop on screen | | yes | only if they were hit |

A server-made particle costs everyone bandwidth and arrives late.

```lua
-- client, once
local Play = require(ReplicatedStorage.VFX.VFXPlay)
local Kit, tex = require(ReplicatedStorage.VFX.VFXKit), require(ReplicatedStorage.VFX.VFXTex)
Play.listen({ VoidBarrage = require(ReplicatedStorage.VFX.VoidBarrage)(Kit, tex) })      -- also preloads

-- attacker's client, at the button press
Play.predict("VoidBarrage", { from = hand, to = targetRoot, chars = { me, target } })
AttackRemote:FireServer(target)

-- server: check range, cooldown, line of sight, then
Play.broadcast("VoidBarrage", { from = attackerHand, to = targetRoot, chars = { attacker, target }, owner = player })
```

`VFXPlay` skips the attacker (they already saw it), skips players further than 260 studs away, keeps at most 10 effects alive and drops the oldest, catches up to 0.12 s of delay, and shows impact frames only to the people in the fight.

**Never trust the client** for who was hit, how hard, or whether the cooldown is over.

## 3. One clock for everything

The effect, damage, animation, sound and camera read **the same beat table**.

```lua
return { charge = 0, release = 0.86, travel = 0.90, hits = { 1.24, 1.41, 1.58, 1.75, 1.92 }, frame = 2.16, payoff = 2.27 }
```

- Server: `task.delay(BEAT.hits[i] - alreadyPassed, damage)`. Client: the layers' `at` values.
- Animation: a marker on the contact frame, `track:GetMarkerReachedSignal("Hit")`. If the animation and the table disagree, move the animation, not the damage.
- Sound: a `call` layer at the same time. A hit sounds late from about 0.03 s, so start sounds on or one frame before the picture.
- Never chain `task.wait()`: each one rounds up to a frame and the errors add up. The Kit runs all layers on one clock.

## 4. Hit-stop and shake

```lua
{ n = "hit-stop", kind = "call", at = BEAT.hits[1], fn = function(ctx) Kit.hitstop(ctx, 0.07) end },
{ n = "hold", kind = "call", at = BEAT.frame, fn = function(ctx) Kit.hitstop(ctx, 0.12, true) end },      -- bodies only, during an impact frame
```

- It stops the fighters' animation tracks and slows the effect to a crawl, then puts both back. Don't anchor bodies the server owns.
- **During an impact frame use `true` (bodies only).** The frame is timed by the effect's own clock, so slowing that clock would stretch the frame past the safe length.
- `fx:SetSpeed` slows particles, beams and ribbons together. A Trail or a Tween would run on: that is why ribbons are cut beams.
- Shake starts when the freeze ends: first kick along the attack, amplitude halves about every 0.08 s, over in 0.3 s. Not on every small hit.

## 5. Loading, so the first use isn't invisible

- `Kit.preload(def)` when the attack is **equipped**, not when it is fired.
- For an ultimate, also play it once out of sight at scale 0.01: that uploads the textures to the graphics card.
- Emitters that emit in the same moment they are cloned sometimes show nothing (reported on DevForum). The Kit builds every layer at the start and emits later, except layers at `at = 0`: give the first layer 0.02-0.03 s if it ever goes missing.

## 6. Cleaning up

`fx:Stop()` runs by itself when the last layer ends. Endless effects need `fx:Finish()` (dies out nicely) or `fx:Stop()` (gone now). Call it when the player dies, unequips or leaves. Everything lives in one folder, so nothing is left behind (T: zero leftovers after six at once).
Don't use `Debris` with a guessed time: it holds 1,000 items and then deletes the oldest early (D).

## 7. Budgets

What costs is **overdraw**: big see-through squares on top of each other. Then the number of emitters. Then textures.

| | Light hit | Heavy | Ultimate |
|---|---|---|---|
| Emitters and beams alive | 5 | 12 | 18 |
| Particles alive | 40 | 150 | 250 |
| Squares filling over ¼ of the screen | 1 | 2 | 4, under 0.3 s |
| Texture memory | shared set | shared set | 1-2 extra sheets |

- Quality first: start from the look, then cut what nobody misses. These are guides, not a reason for a weak effect.
- Engine limits that are real: 400 particles a second per emitter, 100 on phones (D), so key shapes always use `count`.
- 512 px for stills, 1024 px for 4x4 sheets. Share one set between attacks and recolour it: white textures take any colour.
- Our heaviest test: six VoidBarrages at once, 71 fps on the desktop, worst frame 28 ms (T). **A phone wasn't tested.** Before release, try one low-end phone and Studio's quality level 1 and 21.
- Offer "Effects: Full / Reduced". Reduced: other players' attacks lose shards, smoke and halos and keep the star, the ring and the ribbon.

## 8. Checklist before it ships

- [ ] Damage lands on the beat it is drawn on, also at 150 ms ping
- [ ] Works uphill, against a wall, on a moving target, and when the target dies half way through
- [ ] Works when the attacker is behind, above or right next to the target (ribbon length near 0)
- [ ] Two players use it on the same target at the same time
- [ ] Camera close up and from 60 studs
- [ ] Lighting is exactly as before afterwards, also when the player dies during the impact frame
- [ ] "Reduce flashes" and Reduced Motion both work
