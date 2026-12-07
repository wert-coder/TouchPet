# TouchPet Roadmap

**Status:** M5–M8 complete · v0.2.0 and v0.3.0 released

The Living World pass (M5–M7) shipped as 0.2.0. M8 records the 0.3.0
shake-the-tree follow-up. The body below remains the plan that shaped 0.2.

This roadmap covers the Living World pass: fixing the cat's silhouette and
movement, turning the meadow into a layered living place, and adding
selectable scene and companion packs. The order matters. The cat and the
meadow are polished first; variety comes after the foundation is right.

---

## 1. Why this pass exists

Three problems with 0.1:

1. **The cat reads as a person in a cat suit.** Standing and walking are
   front-facing and bipedal: a vertical torso on two legs. The face is cute,
   but the body language is not feline. Sitting is good and should stay.
2. **The meadow is a stage with one tree.** The cherry tree is a strong hero,
   but the middle of the bar is mostly flat grass. There is no depth, no
   second focal point, and little ambient life.
3. **There is only one cat and one place.** The scene is built as a single
   composition rather than a catalogue, so changing either means editing the
   renderer instead of choosing a pack.

The response is not "add more stuff". It is: get the animal's anatomy and
gait right, compose the meadow in layers, then make scenes and companions
first-class, data-driven choices.

---

## 2. Design principles

- **Silhouette first.** If the cat cannot be identified from its outline at
  1×, the pose fails. Detail is secondary to shape.
- **One focal point at a time.** The cat is the highest-contrast object. The
  hero prop (tree, maple, lighthouse) is second. Everything else is texture.
- **Depth in 30 pixels.** Use three ground planes, atmospheric colour, and
  foreground blades. Never let the scene read as stickers on a lawn.
- **Motion with weight.** No teleporting, no skating, no metronome loops.
  Every ambient animation gets a different period and phase.
- **Variety without fragmentation.** Scenes and companions share one rig and
  one palette system. Unique style comes from shape, colour, props, and
  ambient motion, not from forking the renderer.
- **Same budget.** 30 fps, ≤ 5 % average CPU, ≤ 16 MB physical footprint,
  no new permissions, no network, no third-party runtime.

---

## 3. The cat on four paws

### View and rig

The standing/walking sprite is a four-paw side body with a front-facing,
oversized head. The face is the same chibi face as the sit, so the character
does not change identity between poses.

| Part | Specification |
| --- | --- |
| Canvas | 34 × 21, baseline row 20, ground row 25 |
| Body | compact horizontal oval, chest cream, slight belly tuck |
| Head | 13 × 10, oversized, front-facing, same face as the sit |
| Eyes | both 3 × 2 with sparkle and green iris |
| Ears | two pointed triangles, pink inner, independent flick |
| Legs | four 2 px legs, cream socks, far legs one tone darker |
| Tail | 1–2 px curve, dark rings, cream tip, carried high |
| Accessory | collar and gold bell wrapped under the chin |

### Poses

- **Stand / idle:** four paws planted, weight shift, slow tail sway, blink,
  ear flick, occasional look-around and yawn.
- **Walk:** diagonal trot at both wandering and chase speeds. The head stays
  level while the body bobs 1 px between diagonal contacts; paws lift 1 px.
- **Turn:** a short 0.18 s squash and tail whip when direction reverses, so
  the mirror flip is not a pop.
- **Sit:** keep the current front-facing chibi sit. Add a settle frame and a
  small dust puff so the switch from side body to front sit reads cleanly.
- **Sleep:** keep the curled loaf, but rebuild the head and tail from the new
  rig so the anatomy matches.
- **Happy:** open eyes with sparkle, open smile and tongue, blush, hearts.

### Movement rules

- Stride length is tied to actual speed, not time, so paws do not paddle.
- Acceleration and braking stay smooth; the cat leans into acceleration.
- Footfalls spawn a one-pixel dust puff at most twice per stride.
- Tail sway is slower than the gait and trails the body by a few frames.
- The cat never slides sideways; facing changes only during a turn.

### Acceptance

- At 1×, the standing silhouette is wider than it is tall and shows four legs.
- No frame has an upright human-like torso.
- Walk, trot, turn, sit, and sleep are visually distinct and unit-tested.
- The front-facing sit still looks like the cat people liked in 0.1.

---

## 4. The living meadow

### Layer stack

| Layer | Contents | Motion |
| --- | --- | --- |
| Sky | gradient, sun/moon, stars, clouds, birds | slow drift, twinkle |
| Far | hills, distant tree line, cottage or windmill | chimney smoke |
| Mid | hero tree, pond, fence, path, bushes, tall grass | wind sway, ripples |
| Stage | cat, shadow, dust, petals at cat height | gait, particles |
| Foreground | grass blades, flowers, pebbles, drifting seeds | stronger wind |
| Night | fireflies, lit windows, moonlight | pulsing |

### New set pieces for Cherry Meadow

- **Koi pond** in the left pocket (x 6–58), outside the cat's roam range:
  dark teal water, two ripple rings, reeds, cattails, lily pads, two koi.
- **Stone path** curving from the left foreground toward the tree, built from
  irregular 3–5 px stones, behind the cat plane.
- **Weathered fence** with vines and a missing rail, midground left.
- **Fallen log** with bracket mushrooms and moss, right of centre.
- **Distant cottage** on the far hill with a lit window at night and a thin
  curl of chimney smoke at dawn and dusk.
- **Wildflower clusters** instead of evenly scattered singles: daisies,
  bluebells, poppies, lavender, with seed heads.
- **Bluebird** on a cherry branch that hops and looks around.
- **Butterfly** by day, **bee** near flowers, **snail** on the pond bank.
- **Dandelion seeds** drifting on the same multi-frequency breeze as petals.

### Composition rules

- Cat roam range is x 70–586. Keep a 26 px bubble around the cat free of tall,
  high-contrast props.
- Put the pond and fence in the left pocket, the tree and log in the right
  pocket, and leave the centre for the cat and the path.
- No horizontal stretch longer than ~110 px without a texture change or prop.
- Foreground grass lives below the cat's baseline (rows 26–29) so it never
  covers the paws.
- Night keeps at least three readable silhouettes; do not rely on colour alone.

### Acceptance

- A day snapshot has clear far/mid/near depth and at least three animated
  ambient elements besides petals and clouds.
- The cat remains the first thing the eye finds.
- CPU stays within budget after the additions.

---

## 5. Scene and companion packs

### Scene roster

| Scene | Hero | Palette | Ambient life | Night signature |
| --- | --- | --- | --- | --- |
| **Cherry Meadow** | windswept cherry tree | fresh green, blossom pink, warm sky | petals, butterfly, bluebird, koi | fireflies, moon, lit cottage |
| **Autumn Hollow** | old maple with a long limb | amber, rust, moss, pale gold | falling leaves, crow, squirrel, hay bale | jack-o'-lantern glow, fireflies |
| **Snowfall Pines** | snow-laden pines and a frozen pond | blue-grey, spruce, warm window light | snowflakes, cardinal, sled, drifting smoke | aurora, moonlit snow, lit cabin |
| **Seaside Dusk** | leaning palm and a small pier | teal, coral, sand, deep blue | waves, gulls, shells, lighthouse beam | stars, lighthouse sweep, phosphorescence |
| **Lantern Street** *(stretch)* | paper lanterns and a tiny shopfront | indigo, warm amber, neon accents | steam, drifting leaves, window cats | lantern glow, rain-slick reflections |

Each scene supplies a palette, a hero painter, a ground treatment, and an
ambient system. Time of day still applies everywhere.

### Companion roster

| Companion | Species / silhouette | Coat and accessory | Gait | Personality |
| --- | --- | --- | --- | --- |
| **Mochi** | ginger kitten, round head | orange tabby, cream chest, red collar + bell | light diagonal trot | playful, eager |
| **Pip** | tuxedo cat, sleek | black with white bib and socks, teal collar, gold eyes | smooth trot | calm, elegant |
| **Miso** | calico cat, fluffy | white base, orange and black patches, pink collar, plume tail | soft trot | curious, sleepy |
| **Biscuit** | Shiba Inu puppy | cream and orange, curled tail, bandana | bouncy trot | confident, silly |

The cat rig is shared. Characters vary head shape, ear shape, tail shape,
markings, accessory, body proportions, and gait. Palette swaps alone are not
enough to count as a character.

**Stretch:** Clover the bunny with long ears and a hop cycle. Only after the
four core companions are solid.

### Selection UX

The menu bar paw gets two submenus:

```
🐾 TouchPet — 82% happy · 37 pets
────────────────────────────────
Show on Touch Bar
Hide from Touch Bar
────────────────────────────────
Scene        ▸  Cherry Meadow ✓
                Autumn Hollow
                Snowfall Pines
                Seaside Dusk
                Lantern Street
Character    ▸  Mochi ✓
                Pip
                Miso
                Biscuit
Surprise Me
────────────────────────────────
Show Escape Key on Bar
Accessibility for Escape…
────────────────────────────────
About TouchPet
Quit TouchPet
```

- Every scene gets a 140 × 30 preview rendered with the current companion,
  exported at 2× density so it stays sharp in the menu. Every companion gets
  a sitting-sprite preview. Both are cached at menu-open time.
- Checkmarks show the active pair; the header includes both names.
- **Surprise Me** picks a valid pair and persists it.
- Selection saves immediately to `state.json`, not on the 60 s housekeeping
  timer.
- Unknown or missing IDs fall back to Cherry Meadow + Mochi, so 0.1 state
  files keep working.
- Switching plays a 0.45 s ordered-dither crossfade; the cat keeps walking.
  A 1.5 s pixel-font caption names the new scene or companion, then fades.
- No settings window, no global hotkeys, no new permissions.

### Acceptance

- Every scene × companion combination renders at day and night without
  crashes or missing poses.
- Switching is one menu click, visibly smooth, and survives relaunch.
- Menu previews make the choice visual, not a list of unfamiliar nouns.
- Adding a new scene or companion touches its own file and catalogue entry,
  not the whole renderer.

---

## 6. Architecture

### New seams

```
TouchPetKit
  SceneID, SceneStyle, SceneCatalog      data-driven scene definitions
  Scenes/<Name>.swift                    backdrop, ground, ambience, foreground
  SceneCaption                           switch plate and fade timing
  PetID, PetCharacter, PetCatalog         companion definitions
  CatSprite.Morphology                    cat / sleek / fluffy / dog hooks
  PetSprite                              shared quadruped rig, per-character parts
  WorldRenderer                          composes one frame from a pack
TouchPet
  PetState + StateStore                  happiness and WorldSelection in state.json
  MenuBarController                      submenus, previews, checkmarks
  StageView                              frame loop, crossfade, caption
  SnapshotRenderer                       scene, pack, and character review images
```

### Key decisions

- `WorldRenderer.render` gains a `WorldSelection` parameter with defaults, so
  existing tests and snapshot calls keep working.
- `SceneStyle` owns the tagline, accent, and preview hour; the catalogue owns
  the per-scene palette grade. Painters are per-scene enum namespaces, not a
  2,000-line switch.
- `PetCharacter` owns coat colours, morphology, accessory, and gait tuning.
  `PetSprite` branches on morphology, not on character identity, so a new cat
  is mostly data.
- Selections live in `PetState` as a `WorldSelection` with optional decoding;
  old state files and unknown IDs fall back without losing happiness.
- Menu previews are rendered once on menu open and cached; they never enter
  the 30 fps path.
- The crossfade dithers two canvases rendered from the same `SceneState`, so
  the cat keeps walking, and no extra layers or rendering paths are added.

### File plan

```
Sources/TouchPetKit/
  Scenes/SceneCatalog.swift
  Scenes/SceneCaption.swift
  Scenes/AutumnHollow.swift
  Scenes/SnowfallPines.swift
  Scenes/SeasideDusk.swift
  Scenes/LanternStreet.swift              stretch
  Characters/PetCatalog.swift
  Characters/PetSprite.swift
  CatSprite.swift                         shared rig + morphology
  WorldRenderer.swift                     Cherry Meadow painter + dispatch
Sources/TouchPet/
  StateStore.swift                        PetState + WorldSelection
  MenuBarController.swift                 submenus and previews
  StageView.swift                         crossfade and caption
  SnapshotRenderer.swift                  review matrix
Tests/TouchPetKitTests/
  SceneCatalogTests.swift
  ScenePackTests.swift
  PetCatalogTests.swift
  WorldRendererTests.swift
```

---

## 7. Performance budget

| Metric | Budget | How we hold it |
| --- | --- | --- |
| Average CPU | ≤ 5 % | measure every scene; cache static layers if needed |
| Physical footprint | ≤ 16 MB | no scene image assets, no per-frame buffers retained |
| Threads | ≤ 8 | one timer, one render path |
| Frame CPU | ≤ 8 ms | measured 0.080–0.132 ms per scene (release, 620 × 30) |
| Bundle | ≤ 1 MB | procedural art only |
| Crossfade | 0.45 s | measured 0.282 ms per transition frame |

If a scene exceeds budget, cache its static sky/hills/hero layers per hour
bucket and redraw only animated overlays. Do not lower the frame rate first.

---

## 8. Test and review plan

### Unit tests

- Cat silhouette: wider than tall, four feet on the baseline, no upright torso.
- Gait: four distinct phases, alternating legs, tail sway, turn squash.
- Poses: stand, walk, sit, sleep, happy all distinct and non-empty.
- Scenes: each has a recognisable hero colour and at least one animated prop.
- Characters: each renders all poses; no two characters render the same
  silhouette; markings and accessories are present.
- Selection: old state decodes, unknown IDs fall back, round-trip preserves.
- Crossfade progress is clamped and deterministic.

### Snapshot matrix

- Day and night for every scene at 620 × 30 (2× export).
- A 4 × 4 day sheet and a 4 × 4 night sheet covering every scene/companion
  pair, plus the exact 140 × 30 menu previews.
- A pose sheet for every companion: idle, walk, sit, sleep, happy.
- Review at 1× first; if it does not read at 1×, it is not done.

### Manual hardware checklist

- Menu previews and checkmarks are correct.
- Switching scenes mid-walk does not reset the cat or drop input.
- Selection survives quit/relaunch and sleep/wake.
- Petting, calling, chasing, Esc, hide/show still work.
- 20-sample `top` run per scene; record CPU, footprint, threads.

---

## 9. Milestones

### M5 — Cat and meadow polish

- [x] M5.1 Rebuild standing/walking as a four-paw side rig; keep the sit.
- [x] M5.2 Add turn, ear flick, yawn, footfall dust; tune gait.
- [x] M5.3 Layer the meadow: pond, path, fence, log, cottage, wildflowers.
- [x] M5.4 Add bluebird, butterfly, bee, snail, koi, dandelion seeds.
- [x] M5.5 Snapshot review at 1×/2×, tests, performance measurement.

**Done when:** the cat reads as a cat in motion and the meadow has depth
without losing the cat as the focal point.

### M6 — Scene and companion packs

- [x] M6.1 Introduce `SceneStyle`, `SceneCatalog`, `WorldSelection` with no
      visual change.
- [x] M6.2 Add Autumn Hollow, Snowfall Pines, Seaside Dusk one at a time.
- [x] M6.3 Introduce `PetCharacter`, shared quadruped rig, Pip, Miso, Biscuit.
- [x] M6.4 Menu submenus, previews, checkmarks, Surprise Me.
- [x] M6.5 Persistence, fallbacks, crossfade, caption.
- [x] M6.6 Snapshot matrix, tests, docs, performance for every pack.

**Done when:** every scene and companion can be chosen from the menu bar,
switches smoothly, and survives relaunch within budget.

### M7 — Release polish

- [x] README with scene/companion gallery and selector instructions.
- [x] ARCHITECTURE and DESIGN docs.
- [x] CHANGELOG 0.2.0 and CONTRIBUTING.
- [x] Final naming, warnings, dead-code pass.
- [x] 0.2.0 tag and release notes.

### M8 — Shake the tree (v0.3)

A direct-manipulation gesture for the meadow. It should feel physical, not
like a button:

- A short, damped canopy wobble (±2 px, settled by 0.75 s) plus a capped
  burst from the canopy.
- The burst reuses the scene's wind/flutter language; it is an analytic pass
  of at most 22 particles, never a permanent emitter.
- The cat notices: wake, ear flick, turn toward the tree. It keeps its path
  and never walks to the tree.
- Cherry and Autumn expose a canopy target; Snowfall and Seaside return none
  until their hero props get a hook.
- Touch priority is Escape > cat > canopy > ground, with a 0.28 s re-trigger
  cooldown.

- [x] `CanopyShake` age/seed/strength and `CanopyBurst` motion and styles.
- [x] Cherry and Autumn canopy targets, aligned across bar widths.
- [x] Damped canopy offset and capped burst in both scenes.
- [x] `PetBrain.notice(toward:)` wake, ear flick, and look.
- [x] Touch cooldown, priority, and drag re-trigger.
- [x] Ten shake tests, two review sheets, docs, and 0.3.0 release.

**Done when:** a tap or drag visibly shakes the canopy, releases a readable
burst, and makes the cat notice without pulling it off a call or chase.

---

## 10. Risks

| Risk | Mitigation |
| --- | --- |
| Side-view cat reads as a dog or ferret | Oversized round head, short muzzle, high tail, cat ears; review silhouette at 1× with no colour |
| Side walk to front sit pops | 0.15 s turn/settle frame, dust puff; keep the sit the user already likes |
| Meadow becomes cluttered | Composition zones, 26 px cat bubble, contrast budget, 1× review |
| Scene packs fork the renderer | One shared pipeline plus per-scene painters and palette grades; catalogue additions only |
| Characters become palette swaps | Morphology hooks, distinct ears/tails/accessories/gaits, silhouette test |
| Performance regresses | Per-scene 20-sample measurement, static-layer cache, budget gate |
| Menu previews slow opening | Render at menu open, cache per selection, 140 × 30 at 2× only |
| Older state files break | Optional IDs with validated fallbacks; migration test |

---

## 11. Decisions locked for this pass

1. **Four paws, front-facing face.** The front-facing biped is retired; the
   head and face stay chibi and turn toward the viewer.
2. **Keep the front-facing sit.** It was explicitly liked; add a transition.
3. **No audio, no network, no new permissions.** The scene stays local and quiet.
4. **Menu bar is the picker.** No settings window; the Touch Bar stays a stage.
5. **Four scenes and four companions ship first.** Lantern Street and Clover
   the bunny are stretch goals, not launch blockers.
6. **Polish before packs.** M5 must be accepted before M6 starts.

---

## 12. Parked ideas — do not schedule yet

These are deliberately parked. Nothing here starts until M5–M8 are completely
finished, documented, and released.

### TouchPet Arcade

A tiny game that lives in the same 620 × 30 strip. Possible directions:

- **Yarn chase:** the cat bats a rolling yarn ball; tap to swat, keep it in
  play, earn happiness. The ball bounces off the bar edges.
- **Butterfly catch:** a butterfly drifts across the meadow; time taps to
  pounce. Misses are gentle, no fail state.
- **Treat toss:** treats fall from the top; guide the cat to catch them.
  Score is stored locally and shown in the menu bar.

Constraints for any future game:

- It must not compromise the idle companion experience; the pet returns to
  its normal scene when a round ends.
- No new permissions, no network, no accounts, no ads.
- Same 30 fps CPU canvas and performance budget.
- The game is opt-in from the menu, never the default state of the bar.
- Each scene/companion pack should have a small cosmetic hook, not a
  gameplay fork.

**Status:** the first arcade idea shipped as [MochiRun](MOCHIRUN.md) 0.1.0,
a separate app in this repository rather than a mode inside TouchPet. It
keeps the same canvas, the no-new-permissions rule, and the 30 fps budget.
The remaining arcade directions stay parked; TouchPet itself remains a calm
companion.
