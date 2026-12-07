# Design

TouchPet is 620 × 30 pixels. That is the whole canvas: narrower than a
paragraph, shorter than a line of text, and viewed from arm's length on a
glowing strip above the keyboard. Every decision here follows from that.

The goal is not "a pixel-art cat". It is a place you glance at and feel
something for: a cat that reads as a cat, weather that matches the room, and
enough quiet motion that the strip feels alive without asking for attention.

---

## 1. Principles

1. **Silhouette first.** If the pose is not identifiable from its outline at
   1×, it fails. Detail is secondary to shape.
2. **One focal point at a time.** The cat has the highest contrast and the
   cleanest outline. The hero prop is second. Everything else is texture.
3. **Depth in 30 pixels.** Use far, mid, stage, and foreground planes,
   atmospheric colour, and occlusion. Never let the scene read as stickers on
   a lawn.
4. **Motion with weight.** No teleporting, no skating, no metronome loops.
   Ambient animations get different periods and phases.
5. **Variety without fragmentation.** Every scene and companion shares one
   rig, one palette system, and one render order. Style comes from shape,
   colour, props, and motion, not from a fork.
6. **Same budget.** 30 fps, ≤ 5 % average CPU, ≤ 16 MB physical footprint,
   no scene image assets, no network, no new permissions.

The deliberate counter-goal is **calm**. A Touch Bar is in peripheral vision
all day. The scene may be busy, but it must not flash, bounce, or demand
input. Nothing loops faster than a breath.

---

## 2. The pixel grid

The scene renders at native 1×: 620 × 30 logical pixels, with additional
columns available on wider layouts. Documentation images are exported at 2×
and reviewed at 1× first.

Rules:

- **One-pixel intent.** Every feature should survive nearest-neighbour
  scaling. No anti-aliasing, no subpixel gradients, no soft shadows.
- **Horizontal reads.** The canvas is extremely wide and short. Poses and
  props are designed to read as horizontal silhouettes, not tall portraits.
- **Hard edges.** The cat and hero props use a dark outline; distant hills
  and sky do not. Outline weight encodes distance.
- **Dither, not blur.** Gradients are banded or dithered. The crossfade uses
  a 4×4 Bayer matrix, which is a deliberate texture, not an artifact.
- **No text in the scene** except the optional `esc` keycap and the 1.5 s
  switch caption. The product is the scene, not a dashboard.

The bar is 30 rows tall. The ground begins at row 24 and the cat's paws rest
at row 25. Foreground blades live in rows 26–29, below the paws, so they can
overlap the ground without ever covering the cat. The cat's roam range is
x 70–586 on a 620 px bar, leaving room for the Escape key and edge props.

---

## 3. Composition

Every scene uses the same layer stack:

| Layer | Contents | Motion |
| --- | --- | --- |
| Sky | gradient, sun/moon, stars, clouds, distant birds | slow drift, twinkle |
| Far | hills, tree line, headland, cottage or cabin | smoke, beam |
| Mid | hero tree or lighthouse, pond, fence, path, pier | wind sway, ripples |
| Stage | cat, shadow, dust, petals at cat height | gait, particles |
| Foreground | blades, flowers, pebbles, foam, seeds | stronger wind |
| Night | fireflies, lit windows, moonlight, aurora | pulsing |

Composition rules:

- The cat's 26 px bubble stays free of tall, high-contrast props.
- Put the pond and fence in the left pocket; the hero tree and log in the
  right pocket; leave the centre for the cat and the path.
- No horizontal stretch longer than ~110 px without a texture change, prop,
  or value shift.
- At night, keep at least three readable silhouettes. Do not rely on colour
  alone.
- The hero prop is allowed to cross the top of the bar; it is not allowed to
  compete with the cat's face.

Cherry Meadow is the reference composition: pond and fence left, cherry tree
right, cottage and hills far, path and cat centre, grass and flowers in front.
The other scenes keep the same pockets so switching does not move the cat's
visual home.

---

## 4. Palette and time

`Palette.at(hour:)` is a warm, slightly desaturated pixel palette that
interpolates through night, late night, dawn, morning, noon, golden hour,
sunset, and dusk. The sky gradient does most of the emotional work. The
ground is always a step darker and less saturated than the sky, so the cat
sits forward.

Each scene grades the shared palette:

- **Cherry Meadow** — fresh green, blossom pink, warm blue sky; nearly the
  base palette.
- **Autumn Hollow** — amber sky, rust and moss ground, pale gold highlights;
  daylight is pushed warmer, shadows browner.
- **Snowfall Pines** — blue-grey sky, spruce green, snow with a moonlit blue
  cast; snow stays bright at night without becoming pure white.
- **Seaside Dusk** — teal water and sky, coral horizon, warm sand; the sea is
  darker and cooler than the land.

Rules:

- Dawn and dusk stay warm in every scene.
- Night is blue, not black. Keep at least one warm light per scene (window,
  jack-o'-lantern, lighthouse, cottage).
- Avoid pure black and pure white for large areas; reserve them for eyes,
  highlights, and the cat's outline.
- The cat's cream chest and face are the brightest stable value. The scene
  may have brighter transient pixels (sun, snow, foam), but not a brighter
  sustained shape.

---

## 5. The cat

The cat is a 34 × 21 sprite drawn from one rig. The standing head is
front-facing and oversized, using the same ears, eyes, muzzle, and blush as
the sitting pose; the body is a short horizontal oval; four legs are visible;
the tail is carried high with dark rings and a cream tip. The standing
silhouette is wider than it is tall. That is the fix that makes the animal
read as a cat rather than a person in a suit.

### Poses

| Pose | Design |
| --- | --- |
| **Stand / idle** | Four paws planted, weight shift, tail sway, blink, ear flick, occasional look-around and yawn |
| **Walk** | Diagonal trot at wander and chase speeds; the head stays level while the body bobs 1 px between diagonal contacts; paws lift 1 px |
| **Turn** | 0.18 s squash and tail whip so the mirror flip is not a pop |
| **Sit** | Front-facing chibi sit, kept from 0.1 because it is the emotional anchor; settle frame and dust make the turn read |
| **Sleep** | Curled loaf rebuilt on the new rig; slow breathing, twitching ear, drifting Zzz |
| **Happy** | Open eyes with sparkle, open smile and tongue, blush, floating hearts |

The sit and the walk share the same front-facing face. The sit centers that
face over a pear-shaped body; the walk carries it above a side-view torso.
The settle frame and a small dust puff cover the transition. This is more
important than anatomical continuity: the sit is the pose people pet, and it
should look directly at them.

### Motion

- Stride length is tied to actual speed, so paws never paddle.
- Acceleration and braking are smooth; the body leans into acceleration.
- Footfalls spawn at most two 1 px dust puffs per stride.
- Tail sway is slower than the gait and trails the body by a few frames.
- The cat never slides sideways; facing changes only during a turn.
- Blinks, ear flicks, and yawns are independent timers, not a single loop.
- Sleep breathing is slower and shallower than idle breathing.

### Expression

The face is the emotional anchor: large green eyes with a 1 px sparkle,
cream muzzle, pink nose, blush on happy, and closed arcs on sleep. At 1× the
face is only a few pixels, so expression is carried by eye shape and head
tilt, not by detail.

---

## 6. Companions

All companions share the rig and the same walk, sit, sleep, and happy
animation. Differentiation comes from silhouette and data:

| Companion | Silhouette | Coat and accessory | Gait |
| --- | --- | --- | --- |
| **Mochi** | Round head, kitten proportions | Ginger tabby, cream chest, red collar, gold bell | Light diagonal trot |
| **Pip** | Sleek head and body, longer legs | Black with white bib and socks, teal collar, gold eyes | Smooth trot |
| **Miso** | Fluffy body, plume tail | White base, orange and black patches, pink collar | Soft trot |
| **Biscuit** | Dog muzzle, upright ears, curled tail | Cream and orange, red bandana | Bouncy trot |

A palette swap alone is not a companion. Each one changes at least one
silhouette hook — head shape, ear shape, tail shape, body proportion, or leg
length — plus markings and an accessory. The shared rig keeps the animation
budget flat and makes the cast feel like they live in the same world.

---

## 7. Scene identities

Each scene needs one idea you can name from memory.

### Cherry Meadow

**Idea:** a windswept cherry tree and a pond, on a bright spring day.
Hero: the cherry tree with one long left limb and layered blossom clumps.
Motifs: koi pond, stone path, weathered fence, fallen log with mushrooms,
distant cottage, bluebird, butterfly, bee, snail, dandelion seeds.
Night: fireflies, moon, lit cottage window.

### Autumn Hollow

**Idea:** an old maple dropping gold onto a harvested field.
Hero: the maple with a broad amber canopy and a long limb.
Motifs: fence, hay bale, pumpkins, crow, leaf litter, drifting leaves,
jack-o'-lantern.
Night: the jack-o'-lantern is the warm anchor; fireflies and a low moon.

### Snowfall Pines

**Idea:** still, blue snow and a cabin light.
Hero: snow-laden pines around a frozen pond.
Motifs: cabin with a lit window and chimney smoke, cardinal, paw prints,
snowdrifts, a sled.
Night: aurora, moonlit snow, the warm cabin window.

### Seaside Dusk

**Idea:** the last warm light on a working coast.
Hero: a leaning palm and a small pier.
Motifs: waves, foam, gulls, shells, a rowboat, a lighthouse with a rotating
beam.
Night: stars, the lighthouse sweep, phosphorescence in the surf.

The scenes share the cat's stage and the same time of day. They do not share
props or palettes. A switch should feel like walking through a door, not
filtering the same picture.

---

## 8. Shaking the tree

Cherry Meadow and Autumn Hollow expose their hero canopy as a direct touch
target. A tap starts a shake; a drag across the canopy shakes it again at most
every 0.28 s. The gesture is an ornament, not a mode: petting, calling, and
Escape keep their existing rules and priority.

### Motion

- **The canopy moves, the tree does not.** The trunk stays planted; only the
  crown and its branches take a single damped sine, capped at ±2 px and fully
  settled by 0.75 s.
- The first offset is the strongest and each swing loses amplitude. The cat
  is never moved by the shake.
- The hit region is the canopy's horizontal footprint. The bar is only 30 px
  tall, so there is no separate vertical target to draw or explain.

### Burst

- 22 particles per shake (24 in the unused snow hook), with a 1–2 px body.
  They spawn across the canopy, fall with per-particle speed and drift, and
  flutter on the same slow sine language as ambient petals and leaves.
- Colours come from the scene's existing blossom or leaf ramp and are graded
  toward the sky at night. No new palette entries are introduced.
- Each particle is analytic from age and seed: spawn point, velocity,
  lifetime, fade, tone, and width. There is no retained particle list and no
  per-frame buffer; two frames at the same age are identical. The burst is
  gone by 2.4 s, though most particles are gone by about 1.6 s.
- Petals and leaves draw after the cat, like ambient weather, so a burst can
  pass in front of the cat without becoming foreground geometry.

### Cat

- A shake calls `PetBrain.notice(toward:)`: the cat wakes, flicks an ear for
  0.24 s, and turns toward the canopy if it is not walking.
- It never changes a destination. A cat on a call or chase keeps its path and
  facing; only the ear moves.
- There is no pounce in this version. The reaction is a glance, not a game.
- Touch priority is Escape, then cat, then canopy, then ground, so a tap on
  the cat is always petting and a tree tap cannot steal a call.

Only Cherry and Autumn expose a canopy. Snowfall and Seaside return no target
until their hero props get the same treatment.

## 9. Switching and caption

A scene switch is a 0.45 s ordered-dither crossfade between two complete
renders. The 4×4 Bayer pattern is chosen because it looks intentional at
pixel scale; a soft alpha blend would turn the whole bar into mush. At the
halfway point the frame is a checker of two worlds, and the cat remains
solid because both renders share its state.

The caption is a small rounded plate in the top-left: dark translucent fill,
a 1 px accent strip, a 2 px accent dot, and the pixel-font name
`Autumn Hollow · Pip`. It fades in over 0.12 s, holds, and fades out by 1.5 s.
It shifts right when the Escape key is visible. It never covers the cat.

The caption is the only UI in the scene. There is no settings panel, no
tooltip, no HUD.

---

## 10. Readability and accessibility

- **Silhouette check.** The cat must be recognizable in a black fill. The
  four legs, high tail, and pointed ears do the work.
- **Value check.** Convert a scene to greyscale: the cat should still be the
  first shape you find. Snow and sky must not merge; night must not become a
  single dark mass.
- **Colour-blind check.** Scenes do not rely on red/green contrast to
  separate the cat from the ground. Shapes and values carry the composition.
- **Motion check.** Nothing flashes faster than 3 Hz. Ambient motion is
  slow and low-amplitude. The crossfade is a one-time 0.45 s transition.
- **Touch targets.** The cat's hit area is 36 px wide, larger than the
  sprite, and comes before the canopy. The canopy spans the hero crown in
  Cherry and Autumn. The Escape key reserves 52 px. The menu duplicates every
  action.
- **No forced attention.** The app never steals focus, never shows
  notifications, and never animates the menu bar icon.

---

## 11. What we deliberately did not do

- **No tall portrait cat.** It read as a person in a suit. The side rig is
  wider than it is tall.
- **No realistic cat.** The chibi head and big eyes are the emotional hook;
  realism at 30 px reads as mud.
- **No parallax scrolling.** The bar is a stage, not a side-scroller. Depth
  comes from layers and value, not camera motion.
- **No particle storm.** Petals, snow, and leaves are sparse and varied;
  quantity would compete with the cat.
- **No full-tree wobble.** A shake moves the canopy by at most two pixels;
  the trunk, roots, and ground stay put so the world does not feel rubbery.
- **No per-scene UI.** Scene and companion selection lives in the menu bar,
  not in the strip.
- **No asset pipeline.** All art, including the app icon, is code. This keeps
  the bundle under 1 MB and every frame deterministic.

MochiRun ships as a separate game app in the same repository, so TouchPet's
strip stays free of game UI. Snowfall and Seaside still have no shakeable hero;
both are documented in [ROADMAP.md](ROADMAP.md).

---

## 12. The mark

The app icon is a 32 × 32 close crop of Mochi's sitting face on a two-tone
meadow, drawn by `Logo` from the same rig and palette as the strip. `make
icon` exports the ten `iconutil` slots and `Resources/AppIcon.icns`; the
README wordmark is the same master at 5× beside the 3 × 5 font. The mark is
the only art that leaves the 620 × 30 stage, so it follows one rule: if the
face does not read at 32 px, the crop is wrong, not the detail.

---

## 13. Review gates

A scene or pose ships only when:

1. It reads at 1× without explanation.
2. It survives the greyscale and silhouette checks.
3. The cat is the first focal point, then the hero prop.
4. Day and night both have three readable silhouettes.
5. Motion has at least two different periods and no visible loop seam.
6. `make test` and `make snapshots` pass, and the snapshot was reviewed at
   1× and 2×.
7. Renderer time stays under 1 ms/frame at 620 × 30 in release.
8. A direct-manipulation gesture never changes the priority of petting,
   calling, or Escape.
