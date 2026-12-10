# Architecture

The package ships two apps and three library targets. TouchPet is the calm
companion; MochiRun is the endless runner. Both use the same pixel canvas and
the same private Touch Bar adapter, but keep separate simulations, scenes,
bundles, menus, and state. Nearly all visual and behavioural logic is testable
off-screen; the AppKit targets are the only code that knows about windows,
menus, timers, or private frameworks.

```
┌──────────────────────────── TouchPet (app) ────────────────────────────┐
│ AppDelegate   Touch Bar presentation, menu wiring, persistence         │
│ StageView     30 fps loop, touch handling, crossfade, caption          │
│ MenuBarController   status item, Scene/Character menus, previews       │
│ EscapeKeySender     synthetic Escape + Accessibility permission        │
│ StateStore          JSON state                                         │
│ SnapshotRenderer    documentation and QA images                        │
│ IconWriter          iconutil slot export                               │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ imports
┌───────────────────────────────▼────────────────────────────────────────┐
│ TouchPetKit (library, no AppKit)                                       │
│ RGB, Canvas, PixelFont, SplitMix64                                     │
│ Palette, WorldRenderer, Scenes/                                        │
│ Logo (app mark and wordmark)                                           │
│ CatSprite, PetSprite, PetCatalog                                       │
│ PetBrain, Particle                                                     │
└────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────── MochiRun (app) ────────────────────────────┐
│ AppDelegate   Touch Bar presentation, Control Strip tray, wake         │
│ StageView     30 fps loop, taps/swipes, best-score commit              │
│ MenuBarController   status cat, run state, reset, about, quit          │
│ Store               one high score in UserDefaults                     │
│ SnapshotRenderer    composed game frames and sheets                    │
│ IconWriter          iconset slot export                                │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ imports
┌───────────────────────────────▼────────────────────────────────────────┐
│ MochiRunKit (library, no AppKit)                                       │
│ RunnerGame, RunnerTuning, RunnerRenderer                               │
│ MochiRunnerSprite, MochiRunIcon                                        │
│ TouchPetKit (canvas, palette, font, random)                            │
└────────────────────────────────────────────────────────────────────────┘

┌──────────────────────── TouchBarSupport (shared) ──────────────────────┐
│ PrivateTouchBar   the only private-API surface                         │
└────────────────────────────────────────────────────────────────────────┘
```

Neither kit imports AppKit, and neither reads the clock, the environment, or
the filesystem. Callers pass the hour, animation time, width, and game or cat
state into the renderers. That is what makes snapshot renders and unit tests
deterministic.

`TouchBarSupport` is imported by both app targets. It owns the `dlopen` /
`dlsym` symbol table, presentation, dismissal, Control Strip tray items,
presence re-assertion, and the missing-symbol gate.

---

## 1. Frame model

One frame is described by three values:

| Type | Fields | Owned by |
| --- | --- | --- |
| `SceneState` | `catX`, `catPose`, `particles` | `PetBrain` |
| `SceneOptions` | `width`, `hour`, `time`, `showEscapeKey`, `escapePressed`, `canopyShake` | `StageView` |
| `WorldSelection` | `scene`, `character` | `StageView`, persisted by `StateStore` |

`WorldRenderer.render(state:options:selection:)` returns a `Canvas` of
`width × 30` pixels. It is a pure function: no shared mutable state and no
caching between frames.

The bar is 30 px tall. Shared geometry lives on `WorldRenderer`:

| Constant | Value | Meaning |
| --- | --- | --- |
| `barHeight` | 30 | full canvas height |
| `groundTop` | 24 | first ground row |
| `catGroundY` | 25 | row where paws meet the ground |
| `escapeRegionWidth` | 52 | reserved left edge when the keycap is on |

Scenes keep their ground at row 24 and the cat baseline at row 25 so the cat,
shadow, dust, and touch targets stay consistent across packs.

---

## 2. Render pipeline

`WorldRenderer.render` composes every scene in the same order:

1. **Shared sky** — vertical gradient for the selected palette.
2. **Shared celestial layer** — stars at night, sun or moon by hour.
3. **Shared clouds** — slow, multi-period drift.
4. **Scene backdrop** — hills, far trees, sea, headland, cabin, cottage.
5. **Scene ground** — grass, snow, sand, path, pond, pier, props.
6. **Scene pre-cat ambience** — birds, butterflies, bees, koi, gulls, foam.
7. **Shared shadow** — under the cat, following `catX`.
8. **Shared cat** — `PetSprite` with the selected companion.
9. **Scene post-cat ambience** — petals, leaves, snow, spray, canopy burst.
10. **Shared particles** — hearts and Zzz.
11. **Scene foreground** — blades, flowers, litter, foam, pebbles.
12. **Shared Escape key** — optional, left edge.

The cat is drawn after the world and before weather so petals and snow can
pass in front of it. Foreground art stays below row 25 so it never covers the
paws. The Escape key is last so it is always legible.

Cherry Meadow is painted by `WorldRenderer` itself; the other three scenes
are enum namespaces in `Sources/TouchPetKit/Scenes/`:

- `AutumnHollow` — backdrop, ground, maple, falling leaves, foreground.
- `SnowfallPines` — backdrop, ground, snowfall, foreground.
- `SeasideDusk` — backdrop, ground, spray, foreground.

Shared helpers (`wind(at:)`, `SplitMix64`, `Canvas`, `Palette`) keep ambient
motion and colour consistent. `wind` is three summed sines with different
periods so nothing loops in lockstep.

### Palette

`Palette.at(hour:)` defines the base dawn/day/dusk/night keyframes.
`SceneCatalog.palette(for:hour:)` grades that base per scene: amber and rust
for autumn, snow and moonlit blue for winter, teal and coral for the coast.
Dawn and dusk remain warm everywhere; night keeps each scene's signature
light. No painter owns a clock.

---

## 3. Packs

`SceneID` and `PetID` are `String`-backed enums. Their raw values are the
stable IDs written to disk. `SceneCatalog` owns display names, taglines,
accents, preview hours, and palette grades. `PetCatalog` owns morphology,
coat colours, markings, eyes, collar, bell, and outline.

Scenes are selected by a switch in the renderer; companions are data passed
to one shared rig. `CatSprite.Morphology` has four cases — `cat`, `sleek`,
`fluffy`, `dog` — and the rig branches on morphology, never on character
identity. Markings that cannot be expressed as a recolour are applied by
`PetSprite` after the shared sprite is drawn.

Adding a pack is intentionally local: a catalogue entry plus a painter or a
character definition. `docs/PACKS.md` has the step-by-step checklist and the
tests that enforce it.

---

## 4. Frame loop and input

`StageView` runs a 30 fps `Timer` in `.common` mode:

```
now      = systemUptime
delta    = clamp(now - lastTick, 0...0.1)
hour     = local wall clock
brain.tick(delta, width, isNight)
escapeFlash decays
renderFrame(hour, now)
layer.contents = canvas.makeCGImage()
```

The view hands a finished `CGImage` directly to Core Animation with nearest
neighbour filtering. It does not draw through `NSImage` per frame; that was
measurably more expensive on the Touch Bar. The layer is opaque, so no
blending work is needed behind the scene.

Touches are direct-only. Raw `NSEvent` touches are the primary path; a click
and pan recognizer are fallbacks for macOS builds that deliver direct touches
to recognizers but not the view. A flag prevents double handling.

| Gesture | Rule |
| --- | --- |
| Touch in the left 52 px | Escape, if the keycap is visible; 0.4 s debounce |
| Touch begins within 18 px of `brain.x` | Pet; +4 % happiness, 0.24 s cooldown |
| Touch begins on a canopy | Shake the tree; 0.28 s re-trigger cooldown |
| Touch begins elsewhere | Walk to the point at 46 px/s |
| Drag while petting | Keep petting within 22 px, otherwise chase |
| Drag while calling | Follow at 150 px/s, stop 8 px short |
| Drag while shaking | Shake again while still on the canopy |

Priority is Escape > cat > canopy > ground. A canopy never takes a touch that
belongs to the cat or the Escape key.

The brain clamps the cat to a 70–586 px roam range on a 620 px bar. Calling
and chasing use separate speeds and accelerations so a tap feels relaxed and
a drag feels responsive.

### Tree shake

`StageView` stores `treeShakeStart` on `PetBrain.animationTime` and advances a
seed on each accepted tap. It passes `CanopyShake(age:seed:)` through
`SceneOptions`; `WorldRenderer` and the scene painters stay pure. The shake
expires after 2.4 s, and the 0.28 s cooldown caps a drag.

`WorldRenderer.canopyHitRegion(for:width:)` returns the horizontal span of a
scene's canopy, or `nil` when the scene has no interactive hero. Cherry
computes it from the tree's x fraction and canvas width; Autumn exposes it
from its own painter. Snowfall and Seaside return `nil`.

`CanopyBurst` owns the shared swing and burst. The canopy offset is a capped,
damped sine applied by the scene painter, while the trunk is drawn outside
it. Burst particles are computed from `(age, seed)` in a fixed 22-iteration
loop, so no per-frame particle list exists and two renders at the same age
match exactly.

---

## 5. Switching

Selection lives in `StageView`. A switch does four things:

1. Keep the previous `WorldSelection` and start a 0.45 s timer.
2. Set the caption text and accent from the catalogue.
3. Persist immediately via `onSelectionChange` → `AppDelegate.saveState`.
4. Render the new world at once.

For the next 0.45 s each frame renders **both** selections from the same
`SceneState` and combines them with `Canvas.ditherTransition`. The 4×4 Bayer
matrix picks the old or new pixel per position; at progress 0.5 the frame is
a visible ordered dither rather than a muddy alpha blend. At progress 1 the
previous selection is dropped and the loop returns to one render per frame.

Because both renders share the same cat position, pose, particles, and
animation time, the cat walks through the switch instead of resetting. Input
stays live throughout.

`SceneCaption` is drawn for 1.5 s: 0.12 s fade in, hold, 0.30 s fade out. It
is a rounded dark plate with a 1 px scene-accent strip and a pixel-font
label. When the Escape key is visible, the plate shifts right by
`escapeRegionWidth + 4` so the two never overlap.

---

## 6. Menu and persistence

`MenuBarController` is an `NSMenuDelegate`. It rebuilds on `menuNeedsUpdate`,
so happiness, checkmarks, the header, and previews are current without
mutating the menu during AppKit's action dispatch. `menuDidClose` releases
the preview cache and the items that retain those images; the next open
re-renders eight previews in well under a millisecond.

Previews:

- Scene: 140 × 30 at 2× density, rendered with the **current** companion at
  the scene's `previewHour`, then wrapped in an `NSImage` with a 140 × 30
  point size.
- Character: the sitting `PetSprite` at 3×, with a 34 × 21 point size.

`StateStore` writes
`~/Library/Application Support/TouchPet/state.json` atomically, pretty
printed with sorted keys. The schema is `PetState`:

```json
{
  "happiness": 0.82,
  "totalPets": 37,
  "lastSeen": "2026-12-07T09:41:00Z",
  "selection": {
    "scene": "autumnHollow",
    "character": "pip"
  }
}
```

`selection` decodes with `decodeIfPresent`; 0.1 files without it become the
default pair. `WorldSelection.init(from:)` reads the IDs as strings and falls
back per field, so an unknown or removed scene does not discard happiness.
Saving happens immediately on a switch, every 60 s, on hide, and on quit.

---

## 7. Touch Bar adapter

`PrivateTouchBar.swift` is the only file that calls private APIs. It resolves
these symbols at runtime through `dlopen`/`dlsym` and `class_getClassMethod`:

| Symbol | Purpose |
| --- | --- |
| `presentSystemModalTouchBar:placement:systemTrayItemIdentifier:` | own the app region |
| `dismissSystemModalTouchBar:` | give it back |
| `minimizeSystemModalTouchBar:` | hide without dismissing |
| `addSystemTrayItem:` / `removeSystemTrayItem:` | Control Strip paw |
| `DFRElementSetControlStripPresenceForIdentifier` | keep the paw visible |
| `DFRSystemModalShowsCloseBoxWhenFrontMost` | suppress the system ✕ |

The bar is presented with `keepControlStrip: true`, so the Control Strip
remains available. On launch, `missingPieces` lists any unavailable symbol;
if the list is non-empty, the app explains the problem and quits instead of
crashing or silently doing nothing.

Recovery is explicit:

- A 30 s timer re-asserts Control Strip presence.
- Wake, screen-wake, and session-active notifications re-present the bar
  after a 2 s delay if it was visible.
- `Hide from Touch Bar` minimizes; `Show on Touch Bar` presents again.
- TouchPet's Control Strip paw pets the cat when the bar is visible and
  presents it when hidden. MochiRun's Control Strip cat is a play button: it
  presents the game and starts a fresh run.

This is inherently fragile across macOS releases. Keeping the entire private
surface in one file with runtime checks is the mitigation.

---

## 8. Brain

`PetBrain` is a pure struct with a `tick(deltaTime:width:isNight:)` method.
It owns position, velocity, facing, mood, walk phase, happiness, pet count,
particles, and animation time. The public interactions are `pet(toward:)`,
`walk(to:)`, `follow(toward:)`, `notice(toward:)`, and `greet()`.

Moods are `idle`, `walking`, `sitting`, `sleeping`, and `happy`. The cat
wanders on its own, sits after roughly 20 s without interaction, sleeps after
roughly 80 s, and sleeps sooner at night. Petting wakes it. A pet cooldown of
0.24 s stops a drag from generating dozens of hearts per second. A tree shake
uses `notice(toward:)`, which wakes the cat, resets the sit/sleep timer,
starts a 0.24 s ear flick, and turns it toward the tree unless it is already
walking; it deliberately does not change the destination.

`CatPose` is the render-facing snapshot: position phase, facing, mood,
walk phase, blink, ear flick, yawn, turn, and tail phase. `StageView` passes
`brain.catPose()` into `SceneState`; nothing in the renderer knows about the
brain.

---

## 9. Testing and snapshots

`make test` runs 125 Swift Testing cases in 14 suites: 88 TouchPet cases in
11 suites and 37 MochiRun cases in 3 suites. The TouchPet suites cover:

- `RGB`, `Canvas`, `Palette`, and pixel-font primitives.
- `CatSprite` poses, silhouette, and companion differentiation.
- `PetBrain` transitions, happiness, sleep, particles, and input.
- `WorldRenderer` composition, geometry, day/night, and escape region.
- Canopy shake: sway cap and decay, burst visibility and expiry, seed
  determinism, hit regions at 96–1000 px, Escape clearance, the sleeping-cat
  wake, and a walking cat keeping its path.
- Scene packs: distinctness, opacity, widths, full 4 × 4 day/night matrix,
  companion isolation, catalogue metadata, selection codable/fallbacks,
  crossfade endpoints, caption timing, and drawing.
- `PetCatalog` and snapshot-facing invariants.

`make snapshots` runs the app binary with `--snapshot docs/media` and writes:

- day, dusk, night, sleeping, petting, walking, sitting;
- one full-width review per scene;
- a halfway crossfade frame and a caption frame;
- four-phase shake sheets for Cherry Meadow and Autumn Hollow;
- 4 × 4 day and night matrices;
- the exact 140 × 30 menu previews for all 16 pairs;
- sitting companion sprites at 3× and a standing companion lineup;
- the app mark and README wordmark.

MochiRun's `--snapshot docs/media/mochirun` writes eleven game images: ready,
running, jump, slide, dusk, night, game over, new best, a hazard sheet, a pose
sheet, and the app icon. Its scenes are composed with fixed obstacles and fish
rather than left to a random spawner.

Snapshots are the visual regression tool. The rule is review at 1× first; if
a scene or pose does not read at 1×, it is not done.

---

## 10. Performance

Release build, 620 × 30, 600 frames per sample, reference Apple silicon Mac:

| Work | Time |
| --- | --- |
| Cherry Meadow | 0.132 ms/frame |
| Autumn Hollow | 0.114 ms/frame |
| Snowfall Pines | 0.097 ms/frame |
| Seaside Dusk | 0.080 ms/frame |
| Crossfade (two renders + dither) | 0.282 ms/frame |
| App CPU | ~3 % |
| Physical footprint | 13 MB idle, 17 MB after menu use |
| Threads | 3–4 |

The frame budget is 8 ms; the worst scene uses about 1.6 % of it. The
crossfade is a 0.45 s burst and never runs concurrently with menu rendering.
There are no scene image assets, no retained per-frame buffers, and no
background work.

---

## 11. MochiRun

MochiRun reuses the canvas, palette, font, random generator, and Touch Bar
adapter, but not TouchPet's world or brain. Its library target contains four
pieces:

| Type | Responsibility |
| --- | --- |
| `RunnerGame` | whole simulation: phases, physics, spawner, obstacles, fish, shield, scoring, particles, deterministic RNG |
| `RunnerRenderer` | one `Canvas` per frame: sky, parallax, course, cat, HUD, overlays |
| `MochiRunnerSprite` | 18 × 13 run, jump, fall, slide, and dead poses |
| `MochiRunIcon` | 32 × 32 app mark and ten `iconutil` slots |

`RunnerGame` is a `Sendable` value type with no clock and no AppKit. A caller
advances it with `update(deltaTime:)`; inputs are `pressJump`, `releaseJump`,
`pressSlide`, and `releaseSlide`. That is what lets a unit test replay a run
exactly and lets the snapshot tool compose a frame without an autopilot.
`RunnerTuning` collects every feel constant: ground row 25, cat X 86, speed
110–220, acceleration 1.3, jump speed 102, hold gravity 410, release gravity
460, fall gravity 150 (520 near the ground), slide 0.55 s, shield 7 s, and a
0.13 s jump buffer. A held jump peaks just under 12 px, so the 13 px sprite
stays inside the 30 px bar; a tap still peaks near 10.5 px and clears the
tallest ground hazard.

The spawner fills a horizon ahead of the camera. Patterns are rocks, stumps,
thorns, paired and triple rocks, branches, rock-then-branch, branch-with-fish,
and breathers. After each pattern it advances by
`max(trailEnd, maxX) + speed × gap + 16`, where `gap` starts around one to
1.6 seconds and tightens with elapsed time. Fish trails start just after a
hazard and arc through three to five samples. A golden fish is scheduled every
2,600–3,800 px and grants the shield.

`RunnerRenderer.render(game:width:hour:time:best:newBest:)` is pure. It reads
the hour for the palette, the animation time for twinkle and blink, and the
game for everything else. It draws the day/night sky, stars, sun or moon,
clouds, hills, shrubs, cherry trees, ground detail, obstacles, fish, the cat,
shield ring, particles, HUD, and ready/game-over panels.

The app shell mirrors TouchPet's recovery behaviour. `MochiRunStageView` runs
the 30 fps timer and translates direct touches (with click/pan fallbacks) into
jump, slide, start, and retry. It commits a new best once per run on the
dead transition. `MochiRunAppDelegate` presents the bar, installs the Control
Strip play button, re-asserts presence every 30 s, and re-presents after wake.
`MochiRunStore` persists one integer in `UserDefaults`; there is no state file.

### Where to change MochiRun

| Change | File |
| --- | --- |
| Speed, gravity, jump, slide, shield, restart grace | `RunnerGame.swift` (`RunnerTuning`) |
| Spawn patterns, gaps, fish trails, golden cadence | `RunnerGame.swift` |
| Collision boxes, near-miss gap, score formula | `RunnerGame.swift` |
| Background layers, HUD, panels | `RunnerRenderer.swift` |
| Cat poses and animation | `MochiRunnerSprite.swift` |
| App icon and iconset | `MochiRunIcon.swift` |
| Touch handling and 30 fps loop | `MochiRunStageView.swift` |
| Presentation, tray, wake recovery, menu | `MochiRunAppDelegate.swift` |
| High score key | `MochiRunStore.swift`, `MochiRunInfo.swift` |
| Snapshot scenes | `MochiRunSnapshotRenderer.swift` |

MochiRun's player-facing guide is [MOCHIRUN.md](MOCHIRUN.md).

---

## 12. Where to change what

| Change | File |
| --- | --- |
| Sky, sun/moon, stars, clouds, shadow, particles | `WorldRenderer.swift` |
| Cherry Meadow scenery | `WorldRenderer.swift` |
| Autumn / Snow / Seaside scenery | `Scenes/<Name>.swift` |
| Scene names, taglines, accents, palette grade | `Scenes/SceneCatalog.swift` |
| Cat rig and morphology | `CatSprite.swift` |
| Companion coats and accessories | `Characters/PetCatalog.swift`, `PetSprite.swift` |
| Behaviour, mood, and shake reaction | `PetBrain.swift` |
| Canopy swing, burst, and palette | `Scenes/CanopyShake.swift` |
| Canopy hit region | `WorldRenderer.swift`, `Scenes/AutumnHollow.swift` |
| Shake clock, cooldown, touch priority | `StageView.swift` |
| Switch timing and caption placement | `StageView.swift`, `Scenes/SceneCaption.swift` |
| Menu structure and previews | `MenuBarController.swift` |
| State schema and migration | `StateStore.swift`, `SceneCatalog.swift` |
| Touch Bar private calls | `Sources/TouchBarSupport/PrivateTouchBar.swift` |
| Review images | `SnapshotRenderer.swift` |
| App icon and wordmark | `Logo.swift`, `IconWriter.swift` |

See [DESIGN.md](DESIGN.md) for the visual rules and [PACKS.md](PACKS.md) for
the pack checklists.
