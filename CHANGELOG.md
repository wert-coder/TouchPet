# Changelog

All notable changes to TouchPet are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions use
[Semantic Versioning](https://semver.org/).

## [Unreleased]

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
