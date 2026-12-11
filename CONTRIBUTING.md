# Contributing

TouchPet and MochiRun share a small, self-contained Swift package.
Contributions are welcome if they keep both apps local, quiet, and cheap to
run.

By participating, you agree to the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

You need:

- a MacBook Pro with a Touch Bar to test the live app (2016–2022);
- macOS 13 or later;
- a Swift 6 toolchain (Xcode or Command Line Tools);
- no third-party dependencies, package managers, or network access.

The project builds with Command Line Tools alone. If you use full Xcode,
`xcode-select` should point at it.

```sh
git clone https://github.com/wert-coder/TouchPet.git
cd TouchPet
make test
make app
open build/TouchPet.app
```

`make app` produces an ad-hoc signed `build/TouchPet.app`. `make install`
copies it to `~/Applications`. TouchPet is a menu bar app with no Dock icon;
quit it from the paw menu.

---

## Commands

| Command | What it does |
| --- | --- |
| `make build` | debug build |
| `make app` | release build + `.app` bundle + ad-hoc signature |
| `make run` | build and open TouchPet |
| `make test` | run both Swift Testing suites |
| `make snapshots` | regenerate `docs/media/` |
| `make icon` | regenerate `Resources/AppIcon.icns` |
| `make mochirun-app` | release build + `build/MochiRun.app` |
| `make privacy-check` | fail if a built bundle contains a local filesystem path |
| `make mochirun-run` | build and open MochiRun |
| `make mochirun-snapshots` | regenerate `docs/media/mochirun/` |
| `make mochirun-icon` | regenerate `Resources/MochiRun.icns` |
| `make install` | copy the TouchPet bundle to `~/Applications` |
| `make clean` | remove `.build/` and `build/` |

The test suite must stay green. Snapshots are part of review, not a substitute
for tests; a visual change needs both.

For a different Touch Bar width:

```sh
TOUCHPET_STAGE_WIDTH=800 make run
MOCHIRUN_STAGE_WIDTH=800 make mochirun-run
```

For logs:

```sh
log stream --level debug --predicate 'subsystem == "io.github.wertcoder.touchpet"'
log stream --level debug --predicate 'subsystem == "io.github.wertcoder.mochirun"'
```

To reset local state while the app is quit:

```sh
rm ~/Library/Application\ Support/TouchPet/state.json
```

---

## Project layout

```
Sources/TouchPetKit/          pure rendering and behaviour (no AppKit)
  RGB, Canvas, PixelFont      pixel buffer, primitives, SplitMix64
  Palette                     time-of-day keyframes
  WorldRenderer               frame composition and Cherry Meadow
  Scenes/                     scene catalogue, painters, caption
  Characters/                 companion catalogue and shared rig
  CatSprite, PetSprite        quadruped rig and morphology
  PetBrain, Particle          state machine and effects
Sources/MochiRunKit/          pure runner (no AppKit)
  RunnerGame                  simulation, spawner, scoring
  RunnerRenderer              frame composition and HUD
  MochiRunnerSprite           runner poses
  MochiRunIcon                app mark and iconset
Sources/TouchBarSupport/      shared private-API adapter
  PrivateTouchBar             the only private-API surface
Sources/TouchPet/             AppKit shell
  AppDelegate                 lifecycle, menu wiring, persistence
  StageView                   30 fps loop, touches, crossfade
  MenuBarController           status item and pack pickers
  StateStore                  JSON persistence
  SnapshotRenderer            documentation and QA images
  IconWriter                  iconutil slot export
Sources/MochiRun/             game AppKit shell
  MochiRunAppDelegate         bar, tray, wake, menu
  MochiRunStageView           30 fps loop and touches
  MochiRunMenuBarController   status cat and run menu
  MochiRunStore               high score
  MochiRunSnapshotRenderer    composed docs frames
  MochiRunIconWriter          iconutil slot export
Tests/TouchPetKitTests/       Swift Testing suites
Tests/MochiRunKitTests/       runner suites
docs/                         plans, architecture, design, packs, media
```

Dependency rule: `TouchPetKit` and `MochiRunKit` must not import AppKit, read
the clock, touch the filesystem, or use global randomness. The app passes in
time, width, and state. This is what keeps renders deterministic and tests
fast. Private API calls belong in `Sources/TouchBarSupport`, never in a kit.

---

## Style

- Swift 6 tools, language mode 5 (`swiftLanguageModes: [.v5]`).
- Public kit types are `Sendable`; the brain and renderer are value types.
- Prefer small, named drawing functions over one giant switch. Scene
  painters are enum namespaces.
- Use `RGB(hex:)`, `Palette`, `Canvas`, and `SplitMix64`; do not introduce
  colour literals or `Double.random` in the renderer.
- Keep comments about *why*, not *what*. A non-obvious composition rule or
  timing constant deserves a sentence.
- No force unwraps in app code. No `try!`. No silent `catch`.
- No new permissions, network calls, analytics, or third-party packages.
- Keep the private API surface inside `Sources/TouchBarSupport/PrivateTouchBar.swift`,
  resolved at runtime with a clear failure path.

Formatting is conventional Swift: four-space indentation, one type per file,
`MARK` sections for long files. There is no formatter enforced; match the
surrounding code.

---

## Adding a scene or companion

The full checklist is in [PACKS.md](docs/PACKS.md). In short:

**Scene**

1. Add a `SceneID` case and its display/compact names.
2. Add a `SceneStyle` and a palette grade.
3. Create `Scenes/YourScene.swift` with backdrop, ground, ambience, and
   foreground.
4. Dispatch it in `WorldRenderer.render`.
5. Run `make test` and `make snapshots`; review at 1× and 2×.

**Companion**

1. Add a `PetID` case and display name.
2. Add a `PetCharacter` with morphology, coat, markings, eyes, and collar.
3. If the silhouette is new, extend `CatSprite.Morphology` and the rig hooks.
4. Run the tests and regenerate the sprite/preview images.

A recolour alone is not a companion. Change at least one silhouette hook.

---

## Visual review

Before opening a pull request that changes art:

- Look at the 1× PNG first, then the 2× export.
- Check the cat silhouette in solid black.
- Check the scene in greyscale: the cat must still be the first shape.
- Check day and night for at least three readable silhouettes.
- Check the cat's 26 px bubble is free of tall, high-contrast props.
- Check foreground art stays below row 25 (the paws).
- Run `make snapshots` and include the relevant images in the PR.

If it does not read at 1×, it is not done.

---

## Tests

Use Swift Testing (`@Test`, `#expect`). Add a test when you add:

- a new scene or companion (the catalogue-driven matrix should cover it);
- a new mood, pose, or interaction;
- a new persistence field or fallback;
- a timing or geometry constant that other code depends on.

Prefer deterministic inputs. `PetBrain` takes a seed; `WorldRenderer` takes
`hour` and `time`. Avoid sleeping in tests.

Run a single suite while iterating:

```sh
swift test --filter "Scene packs"
```

---

## Commits and pull requests

- Keep commits focused and imperative: `Add autumn scene`, `Fix sleep pose`,
  `docs: describe pack selection`.
- Include tests and snapshots in the same change as the behaviour.
- Do not commit `build/`, `.build/`, or generated user state.
- In the PR, say what changed, why, and what you verified on hardware. Note
  the macOS version and Mac model if the change touches the Touch Bar.
- Screenshots or a short capture are welcome for visual changes.

Small, calm changes are preferred over large rewrites. If a change would
fork the renderer or add a second animation loop, explain why in an issue
first.

---

## Release checklist

TouchPet and MochiRun have separate versions, tags, bundles, and release
notes. A single commit may prepare both, but do not bump TouchPet when only
the game changes.

### TouchPet

1. Update `TouchPetInfo.version`, `CFBundleShortVersionString`, and
   `CFBundleVersion`.
2. Update `CHANGELOG.md` and the status lines in `docs/PLAN.md` and
   `docs/ROADMAP.md`.
3. Run `make test`, `make snapshots`, `make app`, and `make privacy-check`.
4. Launch the app and check the hardware checklist in
   [ROADMAP.md](docs/ROADMAP.md): menu, scene/character switching, petting,
   calling, Escape, hide/show, sleep/wake.
5. Commit, tag `vX.Y.Z`, push the tag, and publish release notes.
6. Close the milestone issue and update any parked-idea issues.

### MochiRun

1. Update `MochiRunInfo.version` and `Resources/MochiRun-Info.plist`
   (`CFBundleShortVersionString` and `CFBundleVersion`).
2. Add a dated `[MochiRun X.Y.Z]` section to `CHANGELOG.md`.
3. Run `make test`, `make mochirun-snapshots`, `make mochirun-app`, and
   `make privacy-check`.
4. Launch the game and check the bar, jump, hold jump, slide, retry, shield,
   reset best, hide/show, Control Strip button, and wake recovery.
5. Commit, tag `mochirun-vX.Y.Z`, push the tag, and publish release notes.
6. Attach `MochiRun-X.Y.Z-arm64.zip`, built with
   `ditto -c -k --keepParent build/MochiRun.app build/MochiRun-X.Y.Z-arm64.zip`.

Both apps are ad-hoc signed, not notarized, and use private APIs. Release
notes should say so plainly and point people at building from source.

The bundle targets strip Swift's debug map before signing so release binaries
do not carry the builder's absolute object-file paths. `make privacy-check`
verifies the built executables, and CI runs it after both bundles are built.

Keep device fingerprints out of the repository and public metadata. Do not
record the build machine's model identifier, exact OS version or build,
hostname, serial number, hardware UUID, or local paths in docs, comments,
screenshots, issues, release notes, or commit messages. Describe reference
hardware generically, such as "Apple silicon Mac".

---

## License

By contributing, you agree that your work is licensed under the MIT License
in [LICENSE](LICENSE).
