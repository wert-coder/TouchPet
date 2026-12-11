# Changelog

All notable changes to TouchPet and MochiRun are documented here. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions
use [Semantic Versioning](https://semver.org/). The two apps keep separate
version lines and release tags.

## [Unreleased]

### Security

- **Release bundles no longer embed local build paths.** Swift release
  binaries keep a debug map with absolute object-file paths, including the
  builder's home directory. `make app` and `make mochirun-app` now strip that
  map before signing, and `make privacy-check` (also run in CI) fails if either
  executable contains a local path. The published TouchPet 0.2.0 and 0.3.0
  and MochiRun 0.1.0–0.1.4 archives were repackaged from the same binaries
  with the debug map removed; versions and behaviour are unchanged.

- **Documentation and public metadata no longer identify the build machine.**
  Performance notes and issue templates describe the reference as an Apple
  silicon Mac instead of a specific model and OS build. The public history,
  tags, release notes, and issue metadata were rewritten to remove the old
  references.

### Added

- **An app icon and wordmark generated from the cat rig.** `Logo` renders a
  32 × 32 close-up of Mochi on a meadow, plus a README lockup. `TouchPet
  --icons DIR` writes the ten `iconutil` slots, and `make icon` produces
  `Resources/AppIcon.icns`; the bundle now declares `CFBundleIconFile`.
- **A standing companion lineup** (`docs/media/18-companions.png`) that shows
  ear, body, tail, and leg silhouettes side by side.

### Changed

- The shake review sheets are now a labelled 2 × 2 crop at 3× so the four
  phases read as a sequence instead of four near-identical full-width rows.
- README scene previews each use a different companion, and the companion
  section uses the standing lineup instead of four copies of the sitting pose.
- `PrivateTouchBar` moved from the TouchPet app into the shared
  `TouchBarSupport` module, and `SplitMix64` is now a public shared utility.
  TouchPet's public behaviour is unchanged; its tests still pass against the
  new module boundary.
- Documentation now points at MochiRun 0.1.4, describes the shield ring's
  final blink accurately, and matches the current runner tuning and test
  counts.

## [MochiRun 0.1.4] — 2026-12-09

*The shield stops chaining, and the branch means slide.*

### Changed

- **Golden fish no longer make the cat immortal.** They now ride above the run
  lane and must be jumped for, spawn far enough apart that a shield always
  expires before the next one, and cannot refresh an active shield. The shield
  still absorbs one hit and grants one second of invulnerability.
- **The branch is now a true slide obstacle.** Its overhang sits two pixels
  higher, so every jump arc collides with it while the low gap stays clear for
  a slide. A downward swipe now always snaps the cat into the slide, even if
  the touch-down jump is already high, so a natural swipe cannot arrive too
  late.

Scoring, flight, TouchPet, and the rest of the course are unchanged.

## [MochiRun 0.1.3] — 2026-12-09

*Snap on touch-down, hang at the top, and stay visible after dark.*

### Changed

- **Jumping starts on touch-down.** The 50 ms tap grace is gone, so a tap
  becomes a jump immediately. A downward swipe recognized a few pixels later
  still converts a fresh, low jump into a slide instead of being ignored.
- **The jump is taller and hangs at the top.** A held jump reaches just under
  the 30 px bar and stays above a triple-rock cluster long enough to clear it,
  while a quick tap still clears the tallest single ground hazard. The
  simulation now advances in fixed 1/60 s substeps, so the arc and collisions
  no longer depend on frame timing.
- **Hazards keep a warm rim at night.** Rocks, stumps, and thorns use lighter
  bodies and an undimmed gold edge; the branch underside is marked the same
  way. They no longer dissolve into the grass after dark, and fish are drawn
  behind hazards so a pickup can never cover one.

Gameplay scoring, persistence, and the course layout are unchanged.

## [MochiRun 0.1.2] — 2026-12-08

*The menu tells the truth.*

### Fixed

- **Show Touch Bar and Hide Touch Bar are mutually exclusive.** AppKit's
  automatic menu-item enabling was overriding the controller, so both
  visibility commands stayed live at once.
- **Reset Best Score disables itself when there is no best to clear.** It also
  turns off immediately after a reset.

Gameplay, scoring, persistence, and the course are unchanged.

## [MochiRun 0.1.1] — 2026-12-07

*Bigger hazards, stronger jumps.*

### Changed

- **Ground hazards are three times easier to read.** Rocks, stumps, and thorns
  are wider, taller, and outlined in near-black against the meadow. The rock
  is 10 × 7, the stump 9 × 8, and the thorn 10 × 8, with the drawn silhouette
  one row larger still. Low branches are 16 px wide.
- **A tap is now a real jump.** Tap height rises from about 6 px to about
  10 px, and a held jump still peaks near 11 px without clipping the cat's ears
  on the top edge. Descent is quicker, so the arc does not float.
- **Near misses require a tighter squeeze.** The bonus now needs a 2 px
  clearance instead of 3, because the larger hazard silhouettes made almost
  every ordinary jump count as a near miss.
- The jump-buffer and slide timings are unchanged. Runs remain deterministic
  for the same seed and inputs.

### Added

- A behavioural test that a tapped jump clears the tallest ground hazard;
  MochiRun now contributes 29 tests.

## [MochiRun 0.1.0] — 2026-12-07

*Mochi's first run.*

MochiRun is a separate game app with its own version line, bundle, icon, and
release cadence. TouchPet remains at 0.3.0.

### Added

- **A side-view endless runner for the 620 × 30 Touch Bar strip.** Mochi runs
  automatically at 30 fps; tap to jump, hold for a higher arc, and swipe down
  to slide. A 0.13 s jump buffer and a 0.45 s retry grace keep one-thumb play
  forgiving.
- **A fair, ramping course.** Rocks, stumps, thorns, paired and triple rocks,
  and low branches arrive in spaced groups. Speed rises from 110 to 220 px/s
  over roughly 85 seconds, and every branch must be slid under rather than
  jumped.
- **Fish trails and a shield.** Silver fish arcs add 12 points each; a golden
  fish adds 40 and starts a 7 s shield that absorbs one collision. Shield
  seconds are shown in the HUD.
- **Near-miss scoring.** Clearing a ground hazard by 3 px or less awards 25
  points and a sparkle burst. Aerial obstacles are excluded because sliding
  under them is mandatory.
- **A clock-driven cherry meadow.** Dawn, noon, golden hour, dusk, and night
  palettes, two cloud layers, parallax hills, shrubs, cherry trees, stars,
  grass, flowers, and a procedural 18 × 13 cat with run, jump, fall, slide,
  and dead poses.
- **A real separate app.** Bundle `io.github.wertcoder.mochirun`, version
  0.1.0, its own `MochiRun.icns`, menu bar cat, Control Strip play button,
  high score in `UserDefaults`, wake recovery, and a 30 s Control Strip
  presence re-assertion. No Dock icon or window.
- **Deterministic docs and tests.** `MochiRun --snapshot` writes eleven
  review images to `docs/media/mochirun/`; `MochiRun --icons` writes the
  ten-slot iconset. Twenty-eight new tests cover physics, scoring, spawn
  fairness, rendering, and art.

### Notes

- Private Touch Bar APIs are required; MochiRun reports missing symbols at
  launch and quits instead of crashing. Touch Bar hardware is required.
- The release build is Apple silicon only, ad-hoc signed, and not notarized.
  There is no audio, network, telemetry, analytics, or cloud score.

## [0.3.0] — 2026-12-07

*Shake the Tree.*

### Added

- **Tree shake in Cherry Meadow and Autumn Hollow.** Tap or drag a canopy to
  start a short, damped branch sway and a capped burst of blossom petals or
  maple leaves. Dragging across the canopy re-triggers at most every 0.28 s.
- **A cat reaction that respects the cat.** A shake wakes a sleeping cat,
  flicks an ear, and turns it toward the tree if it is not already walking.
  It never abandons a call or a chase, and a touch on the cat still wins over
  the tree.
- **`CanopyShake` and `CanopyBurst`** in `TouchPetKit`: age, seed, strength,
  the sway envelope, and an analytic burst pass through
  `SceneOptions.canopyShake`. There is no retained particle buffer, and two
  frames at the same age are identical.
- **Review assets and tests:** four-phase Cherry and Autumn shake sheets
  (`docs/media/15-cherry-shake.png`, `16-autumn-shake.png`), a 16-column
  companions-by-pose sheet (`docs/media/17-pet-poses.png`), and a ten-case
  canopy-shake suite.

### Changed

- Touch priority is now Escape > cat > tree canopy > ground. The renderer
  exposes each scene's canopy hit region so narrow and wide layouts stay
  aligned with the art.
- `PetBrain` gains `notice(toward:)`, which wakes the cat and flicks an ear
  without changing its destination.
- **Standing and walking share the sitting face.** The head is front-facing
  and oversized, sits over the chest instead of hanging off the front, and
  uses smaller triangular ears and a collar tucked under the chin. The body
  is shorter and rounder, with the cream chest separated from the muzzle.
- **The gait is a diagonal trot at every speed.** The head stays level while
  the body bobs between diagonal contacts, and paws swing forward through the
  air and backward while planted.
- **Companion face detail:** Miso's calico patches follow the rig's head and
  body anchors, with an orange far ear and brow, a black near ear, and a
  cheek patch that stays clear of the eyes and muzzle. Biscuit's brows,
  cheeks, nose, and bandana are aligned to the new head; Pip and Mochi keep
  their tuxedo and tabby markings.
- The version is now 0.3.0 (build 3).

### Performance

The idle frame cost is unchanged at 0.080–0.132 ms per scene. An active shake
adds one fixed 22-particle loop and a ±2 px canopy offset; no new buffers are
retained. The scene budget, 30 fps cadence, and memory footprint are unchanged.

## [0.2.0] — 2026-12-07

*Living World.*

### Added

- **Three new scenes** alongside Cherry Meadow: Autumn Hollow (maple, hay
  bale, pumpkins, crow, lit jack-o'-lantern), Snowfall Pines (snow-laden
  pines, frozen pond, cabin, cardinal, aurora), and Seaside Dusk (waves, pier,
  palm, gulls, lighthouse beam, phosphorescence).
- **Three new companions** on a shared quadruped rig: Pip the tuxedo cat,
  Miso the calico, and Biscuit the Shiba Inu puppy, joining Mochi.
- **Scene and Character menus** in the menu bar, with 140 × 30 previews
  rendered with the current companion, checkmarks, taglines, a live header,
  and **Surprise Me**.
- **Animated switching:** a 0.45 s ordered-dither crossfade and a 1.5 s
  pixel-font caption naming the new pair. The cat keeps walking through it.
- **Selection persistence** in `state.json`, with backward-compatible
  decoding and fallbacks for unknown or removed packs.
- **A four-paw cat rig:** low three-quarter side stand and walk, diagonal
  trot at chase speed, turn squash, footfall dust, independent ear flicks,
  blinks, yawns, a compact front-facing sit, a curled sleep loaf, and a happy
  face with hearts.
- **Meadow depth:** koi pond, stone path, weathered fence, fallen log with
  mushrooms, distant cottage with chimney smoke, wildflower clusters, tall
  grass, seed heads, bluebird, butterfly, bee, snail, koi, and dandelion
  seeds.
- **Per-scene palettes and ambience:** scene-graded time-of-day colour,
  fireflies, falling leaves, snowfall, aurora, sea spray, gulls, and a
  rotating lighthouse beam.
- **Review assets and docs:** 4 × 4 day/night pack matrices, exact menu
  previews, companion sprites, a crossfade frame, a caption frame,
  [PACKS.md](docs/PACKS.md), [ARCHITECTURE.md](docs/ARCHITECTURE.md), and
  [DESIGN.md](docs/DESIGN.md).
- **Test coverage:** pack distinctness, opacity and widths, full scene ×
  companion matrix at day and night, companion isolation, catalogue
  metadata, Codable fallbacks, dither endpoints, and caption timing.

### Changed

- The renderer is now one pack-aware pipeline: shared sky, celestial, cat,
  particles, and Escape, plus per-scene backdrop, ground, ambience, and
  foreground.
- The menu rebuilds on open and releases preview bitmaps on close, keeping
  physical memory flat across repeated switches.
- The switch caption shifts right when the Escape keycap is visible.
- The version is now 0.2.0 (build 2).

### Fixed

- The cat no longer reads as a person in a cat suit: standing and walking are
  wider than tall with four visible legs.
- The sit is compact again, the sleep is a curled loaf, and the walk face and
  legs no longer look uncanny.
- Old 0.1 state files no longer reset the cat when a selection is missing.

### Performance

Release build, 620 × 30, reference Apple silicon Mac:

| Work | Time |
| --- | --- |
| Cherry Meadow | 0.132 ms/frame |
| Autumn Hollow | 0.114 ms/frame |
| Snowfall Pines | 0.097 ms/frame |
| Seaside Dusk | 0.080 ms/frame |
| Crossfade | 0.282 ms/frame |

The app uses roughly 3 % CPU, 13 MB physical memory at idle, and 3–4 threads.

## [0.1.0] — 2026-12-06

Initial release.

- A pixel cat on the MacBook Pro Touch Bar: wandering, petting, calling,
  chasing, sitting, sleeping, and greeting.
- A cherry meadow with a pond, path, fence, log, cottage, flowers, and
  day/dusk/night palettes.
- Hearts, Zzz, fireflies, petals, and footfall dust.
- Menu bar paw with happiness, show/hide, Escape key, About, and Quit.
- Happiness, pet count, and last-seen persistence.
- Procedural rendering, snapshot tooling, and unit tests.
