# TouchPet — Build Plan

A tiny pixel cat that lives on the MacBook Pro Touch Bar. It wanders a
meadow that follows the real clock (day, dusk, night with fireflies), reacts
to touch, and keeps you company while you work.

**Status:** M0–M8 complete · v0.2.0 and v0.3.0 released · **Version:** 0.3.0

---

## 1. Product

### Goals

- A living pixel scene on the Touch Bar: not a widget, a place.
- Direct, tactile interaction: tap the ground to call the cat, stroke it to
  make it purr, ignore it and it falls asleep.
- Beautiful at a glance, readable in a 30 pt strip, and cheap to run
  (≤ 5 % CPU on an M1).
- Own the whole stack: Swift + AppKit, no third-party runtime dependency.

### Non-goals (v0.1)

- No App Store distribution (the Touch Bar takeover uses private APIs).
- No accounts, network, telemetry, or analytics.
- No configuration UI beyond the menu bar. The scene is the product.
- No Windows/Linux support. Touch Bar Macs only.

### Target hardware

MacBook Pro with Touch Bar (2016–2022), built and tested on Apple silicon.
Minimum macOS 13 (Ventura).

---

## 2. Experience

| Input | Result |
| --- | --- |
| Tap the cat | Petting: happy eyes, floating hearts, happiness +4 % |
| Drag across the cat | Continuous petting |
| Tap the ground | Cat trots to that spot |
| Drag along the bar | Cat chases your finger |
| Tap or drag a tree canopy | The tree shakes, petals or leaves fall, and the cat notices |
| Tap the optional `esc` keycap | Sends a real Escape key press (off by default when the Mac has a physical Esc) |
| Leave it alone | Sits (~20 s), then curls up and sleeps (~80 s) with drifting Zzz |
| Come back after hours | Greeting hearts and a happier cat |

The scene adapts to the local time of day: dawn, daylight with drifting
clouds, golden hour, sunset, and a night sky with stars, a moon, and
fireflies. The cat sleeps sooner at night.

The art is deliberately chibi: the kitten has a wide head, big green eyes, a
red collar, and a tail carried high. The meadow is anchored by a windswept
cherry tree with one long left limb, layered blossom clumps, and petals that
drift on a multi-frequency breeze rather than falling in a straight line.

The 0.2 pass, planned in [ROADMAP.md](ROADMAP.md), rebuilds standing and
walking as a four-paw side rig so the cat stops reading as a person in a cat
suit, keeps the front-facing sit, adds depth and ambient life to the meadow,
then introduces menu-selected scene and companion packs. The 0.3 pass adds a
direct tree shake to Cherry Meadow and Autumn Hollow, with a capped petal or
leaf burst and a small cat reaction.

The menu bar item (🐾) shows happiness, toggles the bar, toggles the Esc key,
and quits. It also carries the scene and companion pickers: four places and
four companions, each with a rendered preview and a checkmark. **Surprise
Me** picks a new pair. Switching is a 0.45 s ordered-dither crossfade with a
1.5 s pixel-font caption, and the cat keeps walking through it.

Happiness, total pets, last-seen time, and the active scene/companion pair
persist across launches. Old state files and unknown pack IDs fall back to
Cherry Meadow + Mochi. See [PACKS.md](PACKS.md) for the roster, the
add-a-pack guide, and measured per-pack timings.

### Safety and courtesy

- An optional `esc` keycap can be drawn on the left edge for older Touch Bar
  Macs that have no physical Escape key. It is off by default on models with
  a hardware Esc, and needs macOS Accessibility permission to post the key
  event. The app explains this only when the keycap is enabled and pressed.
- The system close box is suppressed; the scene can be hidden and restored
  from the menu bar or the Control Strip paw.
- Everything is local. Nothing leaves the machine.

---

## 3. Engineering

### Stack

Swift 6.4 (language mode 5), SwiftPM, AppKit, CoreGraphics, ImageIO, os.
No external packages. Built with the Xcode Command Line Tools; Xcode is not
required.

### Modules

```
TouchPetKit   pure logic + rendering (no AppKit)
  RGB, Canvas, PixelFont      pixel buffer and drawing primitives
  Palette, WorldRenderer      time-of-day frame composition and dispatch
  Scenes/                     scene catalogue, painters, switch caption
  CatSprite, CatPose          procedural quadruped rig + morphology
  PetSprite, PetCatalog       companion data and shared rig rendering
  Particle                    hearts and Zzz
  PetBrain                    testable state machine + happiness model
TouchPet (app)
  AppDelegate, TouchBarHost   NSApplication, private Touch Bar presentation
  StageView                   frame loop, touches, crossfade, caption
  MenuBarController           status item, scene/companion pickers
  EscapeKey                   CGEvent synthesis + Accessibility prompt
  StateStore                  JSON persistence, including WorldSelection
  SnapshotRenderer            scene, pack, and character PNGs for docs and QA
```

### Rendering

One CPU-side RGBA canvas per frame at 1 pt per art pixel (620×30 on the
reference 13-inch MacBook Pro, the usable app region beside the Control
Strip), composed from primitives, converted to a `CGImage`, and handed to a
`CALayer` with nearest-neighbour scaling at 30 fps. Deterministic
pseudo-randomness keeps stars, grass, and fireflies stable between frames.

Why not layers or a GIF? The scene is procedural (clock, particles,
behaviour), and a flat buffer keeps pixel art crisp and animation simple.

### Touch Bar integration

The app takes over the app region of the Touch Bar with the private calls
used by Pock, MTMR, and Finbar:

- `+[NSTouchBar presentSystemModalTouchBar:placement:systemTrayItemIdentifier:]`
- `+[NSTouchBarItem addSystemTrayItem:]` + `DFRElementSetControlStripPresenceForIdentifier`
- `+[NSTouchBar dismissSystemModalTouchBar:]`
- `DFRSystemModalShowsCloseBoxWhenFrontMost`

All lookups are guarded at runtime. If the symbols disappear, the app shows
a clear alert instead of crashing. This code lives in one file so a future
macOS can be supported by changing one adapter.

### Quality gates

- `swift test` — unit tests for canvas primitives, palette interpolation,
  the pet brain, and scene invariants.
- `make snapshots` — renders day, dusk, night, sleeping, petting, walking,
  every scene, the 4 × 4 day/night pack sheets, the exact menu previews, and
  companion sprites for visual review; they double as README screenshots.
- Manual checklist on hardware: presentation, Esc, petting, chasing,
  sleep, wake, hide/show, login items, quit cleanup.

### Persistence

`~/Library/Application Support/TouchPet/state.json` stores happiness, total
pets, last seen, and the active `WorldSelection`. No other files are written.

---

## 4. Milestones

### M0 — Foundation

- [x] Git repository, package manifest, build and bundle scripts
- [x] Product plan, license, ignore rules
- [x] CI-friendly `make test` target (local, no CI service yet)

**Done when:** `swift build` and `make app` produce a launchable bundle.

### M1 — Rendering core

- [x] RGBA canvas, rounded rects, ellipses, lines, outline dilation
- [x] 3×5 pixel font
- [x] Time-of-day palette with smooth interpolation
- [x] Procedural ginger cat: stand, walk, sit, sleep, happy eyes
- [x] World scene: sky, hills, grass, stars, moon/sun, clouds, fireflies

**Done when:** snapshot renders at day/dusk/night look intentional and
pixel-crisp at 2× device scale.

### M2 — Behaviour

- [x] `PetBrain` state machine: wander, chase, pet, sit, sleep, greet
- [x] Hearts and Zzz particles with lifetimes
- [x] Deterministic RNG; all behaviour unit-tested

**Done when:** `swift test` covers every transition and stays green.

### M3 — App integration

- [x] Touch Bar presentation, Control Strip paw, close-box suppression
- [x] Raw direct-touch handling with tap, drag, and petting semantics
- [x] Optional Esc keycap via CGEvent with Accessibility guidance
- [x] Menu bar: happiness, show/hide, Esc toggle, About, Quit
- [x] Persistence and greeting after absence

**Done when:** the pet runs on hardware through a full day/night cycle and
quits cleanly, restoring the normal Touch Bar.

### M4 — Polish and documentation

- [ ] README with screenshots, install, usage, troubleshooting
- [ ] ARCHITECTURE and DESIGN docs
- [ ] CHANGELOG, CONTRIBUTING
- [x] Snapshot gallery committed under `docs/media/`
- [ ] Final pass: naming, comments, dead code, warnings

**Done when:** a stranger can clone, build, install, and understand the
project without asking questions.

### M5 — Cat and meadow polish (v0.2)

- [x] Rebuild standing and walking as a four-paw side rig; keep the sit
- [x] Add turn, ear flick, yawn, and footfall dust; tune the gait
- [x] Layer the meadow: pond, path, fence, log, cottage, wildflowers
- [x] Add bluebird, butterfly, bee, snail, koi, and dandelion seeds
- [x] Snapshot review at 1×/2×, tests, performance measurement

**Done when:** the cat reads as a cat in motion and the meadow has depth
without losing the cat as the focal point.

### M6 — Scene and companion packs (v0.2)

- [x] Introduce scene and character catalogues with no visual change
- [x] Add Autumn Hollow, Snowfall Pines, and Seaside Dusk
- [x] Add a shared quadruped rig with Pip, Miso, and Biscuit
- [x] Menu submenus with previews, checkmarks, and Surprise Me
- [x] Persistence, fallbacks, crossfade, and caption
- [x] Snapshot matrix, tests, docs, and performance per pack

**Done when:** every scene and companion can be chosen from the menu bar,
switches smoothly, and survives relaunch within budget.

### M7 — Release polish (v0.2)

- [x] README with the scene/companion gallery and selector instructions
- [x] ARCHITECTURE and DESIGN docs
- [x] CHANGELOG 0.2.0 and CONTRIBUTING
- [x] Final naming, warnings, and dead-code pass
- [x] 0.2.0 tag and release notes

**Done when:** a stranger can pick a scene and companion, understand how the
packs work, and judge the app from the README alone.

### M8 — Shake the tree (v0.3)

- [x] Add `CanopyShake` and a bounded analytic burst shared by scenes
- [x] Expose Cherry and Autumn canopy targets; leave Snowfall and Seaside inert
- [x] Add damped ±2 px canopy sway without moving the trunk
- [x] Add a wake/ear-flick/look reaction that preserves the cat's path
- [x] Wire Escape > cat > canopy > ground priority with a 0.28 s cooldown
- [x] Shake tests, four-phase review sheets, docs, and 0.3.0 release

**Done when:** a tap or drag visibly shakes the canopy, releases a readable
burst, and makes the cat notice without pulling it off a call or chase.

---

## 5. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Private Touch Bar APIs change | One adapter file, runtime symbol checks, clear failure alert |
| Direct touches not delivered to the item view | Fallback to `.direct` gesture recognizers (same approach Finbar uses) |
| Esc key requires Accessibility trust | Explain once, link to Settings, keep the key visible and harmless if denied |
| Control Strip disappears or resets | Re-assert presence on launch, wake, and a 30 s timer |
| Item clipped by the Control Strip | Keep the left 66 pt clear of the Esc key and the right 34 pt clear of the rounded end |
| OLED burn-in | Scene animates; no static bright areas; night mode is mostly dark |
| Battery | 30 fps canvas measured at ~3 % CPU and a 13 MB physical footprint on the M1 reference machine; the timer stops when the bar is hidden |
| Tree tap steals a call or pet | Fixed priority Escape > cat > canopy > ground; canopy has a 0.28 s cooldown |

## 6. Decisions (ADR-lite)

1. **CPU pixel buffer over Core Animation/GIF.** Procedural scene, crisp
   pixels, trivial determinism, no asset pipeline.
2. **SwiftPM + Makefile over an Xcode project.** Reproducible from the
   command line, no `.xcodeproj` churn, tests included.
3. **Private API only where unavoidable.** Presentation and Control Strip
   presence; everything else is public AppKit/CoreGraphics.
4. **Menu bar is the only control surface.** v0.1 shipped one scene; v0.2
   adds scene and companion selection there, still with no settings window.
5. **Local-first.** No network entitlement, no telemetry, no crash upload.
