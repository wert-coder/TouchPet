<p align="center">
  <img src="docs/media/logo-wordmark.png" alt="TouchPet — a tiny pixel companion for the Touch Bar" width="700">
</p>

<p align="center">
  <a href="https://github.com/wert-coder/TouchPet/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/wert-coder/TouchPet/ci.yml?branch=main&style=flat-square" alt="CI"></a>
  <a href="https://github.com/wert-coder/TouchPet/releases/tag/v0.3.0"><img src="https://img.shields.io/badge/TouchPet-v0.3.0-green?style=flat-square" alt="TouchPet 0.3.0"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/wert-coder/TouchPet?style=flat-square" alt="License: MIT"></a>
  <a href="#requirements"><img src="https://img.shields.io/badge/macOS-13%2B-lightgrey?style=flat-square" alt="macOS 13+"></a>
  <a href="Package.swift"><img src="https://img.shields.io/badge/Swift-6-orange?style=flat-square" alt="Swift 6"></a>
</p>

TouchPet turns the Touch Bar's app region into a small living place. A cat
wanders a meadow that follows the real clock, naps when you leave it alone,
brightens when you stroke it, and comes running when you tap the ground. Version
0.3 adds a tree you can shake; 0.2 introduced four scenes and four companions,
chosen from the menu bar and remembered between launches.

![Four scenes and four companions](docs/media/12-packs-day.png)

*Rows: Cherry Meadow, Autumn Hollow, Snowfall Pines, Seaside Dusk.
Columns: Mochi, Pip, Miso, Biscuit.*

> **Touch Bar only.** TouchPet is built for MacBook Pro models with a Touch
> Bar (2016–2022) and uses private macOS APIs to own the bar's app region.
> It has nothing to display on Macs without a Touch Bar. No App Store, no
> network, no telemetry, no third-party runtime.

> **Also in this repository:** [MochiRun](docs/MOCHIRUN.md), a separate Touch
> Bar endless runner starring Mochi. It has its own app bundle, icon, menu,
> and high score, and it never changes TouchPet's calm scene.

---

## Features

- **A living scene, not a widget.** Dawn, daylight, golden hour, dusk, and
  night; drifting clouds, ambient wildlife, and per-scene weather.
- **Direct touch.** Tap the cat to pet it, drag across it to keep stroking,
  tap the ground to call it, drag to lead it on a chase.
- **Shake the tree.** Tap or drag the canopy in Cherry Meadow or Autumn
  Hollow for a short branch wobble and a burst of petals or leaves. The cat
  flicks an ear and looks over without abandoning a walk.
- **Four places.** Cherry Meadow, Autumn Hollow, Snowfall Pines, and
  Seaside Dusk, each with its own hero prop, palette grade, ground, and
  ambient life.
- **Four companions.** Mochi, Pip, Miso, and Biscuit share one quadruped rig
  but differ in silhouette, coat, markings, accessory, and gait.
- **One-click switching.** Scene and Character menus render previews with
  your current companion, check the active pair, and offer **Surprise Me**.
  Switches crossfade with a deliberate ordered dither; the cat keeps walking.
- **It remembers.** Happiness, pet count, last seen, and the active
  scene/companion persist in a small JSON file.
- **Tiny footprint.** Procedural pixel art, no scene image assets, roughly 3 % CPU
  and 13–17 MB of physical memory on the reference machine.

---

## Requirements

| | |
| --- | --- |
| Hardware | MacBook Pro with Touch Bar (2016–2022) |
| System | macOS 13 Ventura or later |
| Built and tested on | Apple silicon Mac |
| Toolchain | Swift 6 toolchain (Xcode or Command Line Tools) |

The Escape keycap is optional and uses synthetic keyboard events, which need
Accessibility permission. Everything else works without any permission.

---

## Install

### Download

Grab the latest TouchPet release: [TouchPet 0.3.0 — Shake the Tree](https://github.com/wert-coder/TouchPet/releases/tag/v0.3.0).

1. Download `TouchPet-0.3.0-arm64.zip` and unzip it.
2. Drag `TouchPet.app` to `Applications` and open it.
3. Look for the paw in the menu bar. Quit from the paw menu.

The release build is Apple silicon only, ad-hoc signed, and not notarized.
If Gatekeeper objects, build from source below; Intel Macs build from source.

### Build from source

```sh
git clone https://github.com/wert-coder/TouchPet.git
cd TouchPet
make app
open build/TouchPet.app
```

Or install into `~/Applications`:

```sh
make install
open ~/Applications/TouchPet.app
```

`make app` builds a release binary and ad-hoc signs a self-contained
`build/TouchPet.app`.

TouchPet is a menu bar app with no Dock icon. Quit it from the paw menu.

---

## Using it

| Input | What happens |
| --- | --- |
| Tap the cat | Petting: happy face, floating hearts, happiness +4 % |
| Drag across the cat | Continuous petting |
| Tap the ground | The cat trots to that spot |
| Drag along the bar | The cat chases your finger, then settles |
| Tap or drag a tree canopy | Shakes the tree and releases petals or leaves |
| Leave it alone | Sits after ~20 s, curls up and sleeps after ~80 s |
| Return after hours | Greeting hearts and a small happiness boost |
| Tap the optional `esc` keycap | Sends a real Escape key press |

### Shake the tree

In Cherry Meadow and Autumn Hollow, tap or drag the hero canopy. The crown
sways a couple of pixels and lets go of a short burst of blossom petals or
maple leaves; drag across it to shake again. A sleeping cat wakes and flicks
an ear toward the sound; a walking cat keeps its path.

![Four moments of a cherry shake](docs/media/15-cherry-shake.png)

*Cherry Meadow at 0, 0.18, 0.45, and 1.1 s after one tap. Autumn Hollow uses
the same gesture with maple leaves
([sheet](docs/media/16-autumn-shake.png)).*

Open the paw in the menu bar to:

- see happiness and the current scene · companion;
- show or hide the Touch Bar takeover;
- choose a **Scene** or **Character** from previews with checkmarks;
- hit **Surprise Me** for a new pair;
- toggle the Escape keycap or open Accessibility settings;
- open About or Quit.

Switching is a 0.45 s ordered-dither crossfade between the old and new
worlds, followed by a 1.5 s pixel-font caption. The cat keeps its position,
walk phase, particles, and touch state throughout.

![Scene switch caption](docs/media/14-caption.png)

### Scenes

| | | | |
| --- | --- | --- | --- |
| ![Cherry Meadow](docs/media/packs/cherryMeadow-mochi.png) | ![Autumn Hollow](docs/media/packs/autumnHollow-pip.png) | ![Snowfall Pines](docs/media/packs/snowfallPines-miso.png) | ![Seaside Dusk](docs/media/packs/seasideDusk-biscuit.png) |
| **Cherry Meadow** | **Autumn Hollow** | **Snowfall Pines** | **Seaside Dusk** |
| Blossom, koi pond, cottage | Maple gold, pumpkins, crow | Snow, pines, frozen pond, aurora | Waves, pier, lighthouse beam |

*Each scene is shown with a different companion; the full 4 × 4 matrix is
above.*

### Companions

![Mochi, Pip, Miso, and Biscuit standing](docs/media/18-companions.png)

| Companion | Look | Accessory | Gait |
| --- | --- | --- | --- |
| **Mochi** | Ginger tabby, round head | Red collar and gold bell | Light trot |
| **Pip** | Tuxedo, sleek | Teal collar, gold eyes | Smooth trot |
| **Miso** | Calico, fluffy | Pink collar, plume tail | Soft trot |
| **Biscuit** | Shiba Inu, upright ears | Red bandana, curled tail | Bouncy trot |

The cast shares one rig, but the standing silhouettes differ in ears, body,
tail, and leg length. The
[full pose sheet](docs/media/17-pet-poses.png) shows every walk phase.

---

## MochiRun

![MochiRun](docs/media/mochirun/02-running.png)

MochiRun is the other app in the repository: an endless runner for the same
620 × 30 strip. Tap to jump, hold for a little extra height, and swipe down
to slide under branches. Fish trails feed the score, a golden fish grants a short
shield, and tight jumps pay near-miss bonuses. The meadow follows the clock,
the course ramps from 110 to 220 px/s, and the best score is saved locally.

```sh
make mochirun-app
open build/MochiRun.app
```

It is a separate menu bar app (`io.github.wertcoder.mochirun`) with no Dock
icon, so it can sit next to TouchPet. Both share the same pixel canvas and
Touch Bar adapter, but neither forks the other's loop.

Read [docs/MOCHIRUN.md](docs/MOCHIRUN.md) for controls, scoring, the full
architecture, and the snapshot set.

---

## How it works

Each app is a thin AppKit shell over a pure rendering and simulation library,
with the pixel and Touch Bar plumbing shared:

```
TouchPetKit (shared)                TouchPet (app)
  RGB, Canvas, PixelFont              AppDelegate
  Palette, WorldRenderer              StageView (30 fps loop, touches)
  Scenes/ (catalogue + painters)      MenuBarController
  CanopyShake                         EscapeKeySender
  CatSprite, PetSprite, PetCatalog    StateStore
  PetBrain, Particle                  SnapshotRenderer
  Logo (app mark and wordmark)        IconWriter

TouchBarSupport (shared)            MochiRunKit + MochiRun (game)
  PrivateTouchBar                     RunnerGame, RunnerRenderer
                                      MochiRunnerSprite, MochiRunIcon
                                      StageView, MenuBarController
```

`PrivateTouchBar` lives in `TouchBarSupport` and is the only place that calls
private `DFRFoundation` symbols; both apps import it. `TouchPetKit` supplies
the pixel canvas, palette, font, and deterministic random generator to both
renderers. The two apps keep separate simulations, scenes, bundles, icons,
menus, and state.

`WorldRenderer.render` composes a frame from one shared pipeline: sky,
sun/moon, stars, clouds, scene backdrop, ground, cat, particles, scene
ambience and foreground, then the Escape key. Scenes supply layers and a
palette grade; companions supply a morphology, coat, markings, accessory, and
gait. Neither forks the frame loop. A shake is a `CanopyShake(age:seed:)` on
`SceneOptions`; the renderer stays pure, and `StageView` owns the clock, touch
priority, and cooldown.

The private symbols are resolved at runtime; if a macOS update removes one,
the app reports it at launch instead of crashing.

More detail:

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — modules, render loop,
  Touch Bar adapter, selection, persistence, testing.
- [docs/MOCHIRUN.md](docs/MOCHIRUN.md) — the runner's controls, scoring,
  components, and snapshot set.
- [docs/DESIGN.md](docs/DESIGN.md) — art direction, palette, composition,
  cat rig, motion rules.
- [docs/PACKS.md](docs/PACKS.md) — the full roster, menu UX, performance, and
  guides for adding a scene or companion.

### Performance

Release build, 620 × 30, sitting pose, 600 frames per sample, reference
Apple silicon Mac:

| Measurement | Result |
| --- | --- |
| Cherry Meadow render | 0.132 ms/frame |
| Autumn Hollow render | 0.114 ms/frame |
| Snowfall Pines render | 0.097 ms/frame |
| Seaside Dusk render | 0.080 ms/frame |
| Crossfade frame | 0.282 ms/frame |
| App CPU | ~3 % |
| Physical footprint | 13 MB idle / 17 MB after menu use |
| Threads | 3–4 |

The renderer uses 0.6 % of one core at 30 fps in the busiest scene. There are
no retained per-frame buffers and no scene image assets.

---

## Development

```sh
make test              # 125 tests in 14 suites
make snapshots         # regenerate docs/media/ (1×/2× review images)
make icon              # regenerate Resources/AppIcon.icns
make app               # release bundle at build/TouchPet.app
make run               # build and open

make mochirun-app      # release bundle at build/MochiRun.app
make mochirun-run      # build and open the game
make mochirun-snapshots # regenerate docs/media/mochirun/
make mochirun-icon     # regenerate Resources/MochiRun.icns
```

`TOUCHPET_STAGE_WIDTH=800` overrides the measured Touch Bar width when
working on another layout; `MOCHIRUN_STAGE_WIDTH` does the same for the game.
`TouchPet --snapshot DIR` and `MochiRun --snapshot DIR` render their review
sets without launching the apps.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the project layout, style, and
pack checklists.

---

## Troubleshooting

**Nothing appears on the Touch Bar.**
Make sure TouchPet is running (paw in the menu bar) and the menu's
**Show on Touch Bar** item is enabled. TouchPet needs a real Touch Bar Mac;
it cannot draw on an external keyboard or in the Touch Bar simulator. If
macOS removed the private symbols TouchPet depends on, the app shows an
alert with the missing names and quits.

**The paw is missing.**
The menu bar may be full. Quit other menu bar apps or use a menu bar manager;
TouchPet has no Dock icon by design.

**Escape does not fire.**
Grant Accessibility access in System Settings → Privacy & Security →
Accessibility. Rebuilding with a new ad-hoc signature can require removing
and re-adding TouchPet in that list. The keycap is off by default on Macs
with a physical Escape key; enable it under **Show Escape Key on Bar**.

**The bar did not come back after sleep.**
TouchPet re-presents itself after wake and screen wake, and re-asserts its
Control Strip paw every 30 s. If it is still missing, toggle **Hide from
Touch Bar** / **Show on Touch Bar**, or relaunch the app.

**I want a fresh cat.**
Quit TouchPet, then remove
`~/Library/Application Support/TouchPet/state.json`. The next launch starts
at 60 % happiness with Cherry Meadow + Mochi.

**The build prints linker search-path warnings.**
Recent Command Line Tools installations add nonexistent
`/Library/Developer/CommandLineTools/...` search paths. They are harmless;
the build still succeeds.

Logs:

```sh
log stream --level debug --predicate 'subsystem == "io.github.wertcoder.touchpet"'
```

---

## Project status

Version 0.3.0. The scene/companion catalogue, cat rig, meadow, switching,
persistence, tree shake, tests, and documentation are complete. Cherry Meadow
and Autumn Hollow have shakeable canopies; Snowfall Pines and Seaside Dusk
keep their hero props non-interactive for now.

MochiRun 0.1.4 ships from the same repository as a separate game app. It does
not replace or alter TouchPet's calm default state; see
[docs/MOCHIRUN.md](docs/MOCHIRUN.md).

See [CHANGELOG.md](CHANGELOG.md) for release history,
[CONTRIBUTING.md](CONTRIBUTING.md) for the development workflow, and
[SECURITY.md](SECURITY.md) for private reporting.

## License

MIT. See [LICENSE](LICENSE).
