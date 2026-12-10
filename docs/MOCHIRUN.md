# MochiRun

MochiRun is Mochi's tiny endless runner for the MacBook Pro Touch Bar. It is a
separate app in the TouchPet repository: TouchPet stays a calm companion,
while MochiRun turns the same 620 × 30 strip into a one-thumb game. There is
no Dock icon, no window, no audio, and no network.

![Running through the meadow](media/mochirun/02-running.png)

Mochi runs on his own. You tap to jump, hold for a little extra height, and
swipe down to slide under a low branch. Fish trails pull him through the air; a
golden fish grants a shield. The course speeds up, and the only thing carried
between launches is a local best score.

---

## Install

Grab [MochiRun 0.1.4 — Shield Fix and Real Slide Branch](https://github.com/wert-coder/TouchPet/releases/tag/mochirun-v0.1.4),
download `MochiRun-0.1.4-arm64.zip`, unzip it, and open `MochiRun.app`.

To build from source instead:

```sh
git clone https://github.com/wert-coder/TouchPet.git
cd TouchPet
make mochirun-app
open build/MochiRun.app
```

Or build and launch in one step:

```sh
make mochirun-run
```

MochiRun 0.1.4 is Apple silicon only, ad-hoc signed, and not notarized. It
uses private Touch Bar APIs, so it needs a MacBook Pro with a Touch Bar
(2016–2022) and macOS 13 or later. There is nothing to render on other Macs.
Quit from the cat menu in the menu bar; there is no Dock icon to click.

`make mochirun-app` writes `build/MochiRun.app`. The bundle is
`io.github.wertcoder.mochirun`, so it installs safely next to TouchPet. The
icon comes from `make mochirun-icon`, which renders the ten `iconutil` slots
from the same pixel-art code as the game.

---

## Play

| Input | Action |
| --- | --- |
| Tap while ready | Start a run |
| Tap while running | Jump |
| Hold after a tap | A little extra height; let go early for a shorter hop |
| Swipe down | Slide under a branch |
| Tap after a crash | Retry once the retry prompt appears |
| Cat in the Control Strip | Show the game, or start a new run |
| 🐈 in the menu bar | Show/hide, new run, reset best, about, quit |

The stage uses raw direct touches when macOS provides them and falls back to
click and pan recognizers. Jumping starts on touch-down, with no wait for the
gesture to resolve. A downward swipe is recognized after 5 px of travel and
always snaps the cat back to the ground in a slide, even if the touch-down jump
has already risen. That keeps the slide command reliable without delaying taps.

The frame loop renders at 30 fps on a normal run-loop timer, but the simulation
advances in fixed 1/60 s substeps. The jump arc, collisions, and spawn timing
therefore behave the same whether a frame arrives early or late. When the bar
is hidden the loop stops and the game world freezes; showing it again resumes
exactly where it was.

---

## Mechanics

### Course

The ground scrolls left at 110 px/s and ramps to 220 px/s over about 85
seconds. Obstacles arrive in fair groups with roughly a second of reaction
space between them, thinning to that floor as speed rises.

| Hazard | Size | Answer |
| --- | --- | --- |
| Rock | 10 × 7 px | Jump |
| Stump | 9 × 8 px | Jump |
| Thorn | 10 × 8 px | Jump |
| Branch | 16 px wide, hangs at rows 11–15 | Slide |

Ground hazards appear alone, in pairs, and in tight triple-rock clusters. The
branch is a true overhang: every jump arc still overlaps it, so it must be slid
under, never jumped. A 0.13 s jump buffer makes a tap just before touchdown
still count. A tapped jump peaks at about 10.5 px, and holding reaches just
under 12 px and hangs at the top long enough to clear a triple-rock cluster.

### Fish and shields

Fish ride in arcs of three to five, usually after a hazard. Each silver fish
is worth 12 points. A golden fish rides above the run lane, so it has to be
jumped for; it is worth 40 and starts a 7 s shield ring. The first collision
breaks the shield instead of the run and grants one second of invulnerability.
Another golden fish cannot refresh an active shield, and golden fish are spaced
farther apart than the shield lasts, so a single pickup can never chain into
permanent invincibility. The ring blinks at 3 Hz during its final 1.2 seconds.

![Fish arc ahead of a jump](media/mochirun/03-jump.png)

### Near misses

A ground hazard cleared by 2 px or less awards a near miss: 25 points and a
small sparkle burst. Sliding under a branch is required, not a flourish, so
branches never pay the bonus.

### Score

```
score = distance / 7
      + 12 × silver fish
      + 40 × golden fish
      + 25 × near misses
```

The HUD shows the score, the fish count, and the remaining shield seconds.
The best score is stored in `UserDefaults` under `mochirun.bestScore`; there
is no run history, account, or other state. Reset Best Score clears both the
stored value and a "new best!" title that is still on screen.

### Fail and retry

A collision without a shield ends the run immediately. The crash burst plays
for 0.45 s before taps can retry, so a jump tap cannot skip the game-over
panel. The panel keeps the final score, the best, and a blinking retry prompt.
A run that beats the best gets a gold "new best!" title.

| | |
| --- | --- |
| ![Game over](media/mochirun/07-gameover.png) | ![New best](media/mochirun/08-newbest.png) |

---

## The meadow

MochiRun has one continuous place: a cherry meadow under a clock-driven sky.
The renderer interpolates a day palette from dawn through noon, golden hour,
dusk, and night. Stars fade in, the sun becomes a moon, clouds drift at two
parallax depths, and cherry trees, soft shrubs, grass blades, flowers, and
pebbles scroll at different rates. The art is procedural; there are no image
assets in the bundle.

| Dusk | Night |
| --- | --- |
| ![Dusk](media/mochirun/05-dusk.png) | ![Night](media/mochirun/06-night.png) |

The cat is an 18 × 13 pixel sprite with run, jump, fall, slide, and dead
poses. Run frames cycle with speed; the slide pose is genuinely low, not just
a squashed standing frame.

![Runner poses](media/mochirun/10-sprites.png)

The hazards and pickups are readable silhouettes at 1×, not just at review
scale:

![Hazard and pickup sheet](media/mochirun/09-obstacles.png)

---

## Architecture

MochiRun shares the low-level pixel plumbing with TouchPet and keeps the game
logic separate from AppKit.

```
TouchPetKit                         MochiRunKit
  RGB, Canvas, PixelFont              RunnerGame (pure simulation)
  Palette, Randomness                 RunnerRenderer (pure frame)
                                      MochiRunnerSprite
                                      MochiRunIcon

TouchBarSupport                     MochiRun (app)
  PrivateTouchBar                     AppDelegate (bar, tray, wake)
                                      StageView (30 fps, touches)
                                      MenuBarController
                                      Store (best score)
                                      SnapshotRenderer, IconWriter
```

`RunnerGame` has no clock, no AppKit, and no global state. It owns phases,
physics, the spawner, obstacles, fish, the shield, near misses, particles, and
a deterministic `SplitMix64` generator. `RunnerRenderer.render` takes a game
snapshot plus width, hour, time, best score, and a `newBest` flag, and returns
a `Canvas`. That makes every documented frame reproducible from a seed.

`TouchBarSupport` is the only place that resolves private `DFRFoundation`
symbols. Both apps present the bar with `keepControlStrip: true`, keep their
own tray item alive, re-assert Control Strip presence every 30 s, and
re-present after wake. If a required symbol disappears in a macOS update,
MochiRun reports the missing name and quits instead of crashing.

Unlike TouchPet, MochiRun's tray cat is a play button: it always presents the
game and starts a fresh run. TouchPet's paw keeps petting the cat.

More detail lives in [ARCHITECTURE.md](ARCHITECTURE.md).

---

## Development

```sh
make test               # all TouchPet + MochiRun tests
make mochirun-app       # release bundle at build/MochiRun.app
make mochirun-run       # build and open
make mochirun-snapshots # regenerate docs/media/mochirun/
make mochirun-icon      # regenerate Resources/MochiRun.icns
```

`MOCHIRUN_STAGE_WIDTH=800` overrides the design width when testing another
layout. `build/MochiRun.app/Contents/MacOS/MochiRun --snapshot DIR` and
`--icons DIR` expose the documentation renderers without launching the game.
`--version` and `--help` are also available.

The deterministic snapshot set covers ready, running, jump, slide, dusk,
night, game over, new best, the hazard sheet, the pose sheet, and the icon:

```sh
.build/debug/MochiRun --snapshot docs/media/mochirun
```

Review at 1× first. If a pose or hazard does not read at 1×, it is not done.

### Tests

MochiRun contributes 37 Swift Testing cases in 3 suites:

- **Runner game** — ready/running/dead, start clearance, jump arc and ceiling,
  variable jump height, tapping over the tallest hazard, fixed-step
  frame-rate independence, a swipe canceling a fresh or high jump, slide
  hitbox, branch collision and its unjumpable overhang, near misses, rock
  collision, shield absorption, expiry, and refresh rules, golden fish
  collection height and cadence, fish collection and trails, spawn fairness,
  distance score, speed ramp, deterministic replay, restart, and obstacle
  geometry.
- **Runner renderer** — canvas dimensions, day/night, night hazard contrast,
  content, the game-over panel, and the new-best treatment.
- **Runner art** — pose bounds, run animation and slide silhouette, and the
  icon/iconset.

The project total is reported by `make test`.

---

## Limits

- **Touch Bar only.** There is no fallback window, simulator target, or
  external-keyboard rendering path.
- **Private APIs.** The app owns the Touch Bar's app region. A macOS update
  can remove the symbols it needs; the launch check and single adapter file
  are the mitigation.
- **No audio, network, telemetry, accounts, or cloud scores.** The best score
  is local and reset from the menu.
- **One character and one place.** MochiRun is intentionally a small, focused
  game; scene and companion packs remain TouchPet features.
- **Ad-hoc signing.** Release builds are not notarized. Build from source if
  Gatekeeper objects.

---

## License

MIT. See [LICENSE](../LICENSE).
