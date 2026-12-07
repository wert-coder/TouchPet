# Changelog

All notable changes to TouchPet are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions use
[Semantic Versioning](https://semver.org/).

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
