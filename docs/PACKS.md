# Scene and companion packs

TouchPet 0.2 turns the single meadow into a small catalogue: four places and
four companions, chosen from the menu bar and remembered between launches.
The renderer stays one pipeline. A pack supplies art and data; it does not
fork the frame loop, the brain, or the Touch Bar integration.

![Four scenes by day](media/12-packs-day.png)

Rows: Cherry Meadow, Autumn Hollow, Snowfall Pines, Seaside Dusk.
Columns: Mochi, Pip, Miso, Biscuit.

---

## Choosing a pack

Open the paw in the menu bar:

- **Scene** lists the four places with a rendered 140 × 30 preview of the
  current companion in each one. The active scene has a checkmark.
- **Character** lists the four companions with a sitting sprite. The active
  companion has a checkmark.
- **Surprise Me** picks a different scene-and-companion pair.
- The menu header names the current pair, for example
  `Autumn Hollow · Pip`.

Selection saves immediately to
`~/Library/Application Support/TouchPet/state.json`:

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

State files from 0.1 have no `selection`; they open as Cherry Meadow + Mochi.
Unknown or removed pack IDs fall back the same way instead of discarding the
cat's happiness.

Switching is a 0.45 s ordered-dither crossfade between two already-rendered
canvases. A 1.5 s pixel-font caption names the new pair, then fades. The cat
keeps its position, walk phase, particles, and touch state throughout; only
the world around it changes.

![Mid-switch dither](media/11-crossfade.png)

The caption is a translucent plate with the scene accent strip. It fades in
over 0.12 s, holds, and fades out by 1.5 s:

![Switch caption](media/14-caption.png)

---

## Scenes

| Scene | Hero and signature | Palette | Ambient life |
| --- | --- | --- | --- |
| **Cherry Meadow** | Windswept cherry tree, koi pond, cottage | Fresh green, blossom pink, warm sky | Petals, butterfly, bluebird, bee, koi, fireflies |
| **Autumn Hollow** | Old maple, fence, hay bale, lit jack-o'-lantern | Amber, rust, moss, pale gold | Falling leaves, crow, drifting leaf litter, fireflies |
| **Snowfall Pines** | Snow-laden pines, frozen pond, cabin | Blue-grey, spruce, warm window light | Snowfall, aurora, cardinal, paw prints |
| **Seaside Dusk** | Leaning palm, pier, lighthouse, rowboat | Teal, coral, sand, deep blue | Waves, foam, gulls, lighthouse beam, spray |

Each scene uses the shared time-of-day palette and then grades it. Dawn and
dusk stay warm everywhere; night keeps each place's signature light.

| Cherry Meadow | Autumn Hollow |
| --- | --- |
| ![Cherry Meadow](media/packs/cherryMeadow-miso.png) | ![Autumn Hollow](media/packs/autumnHollow-miso.png) |
| **Snowfall Pines** | **Seaside Dusk** |
| ![Snowfall Pines](media/packs/snowfallPines-miso.png) | ![Seaside Dusk](media/packs/seasideDusk-miso.png) |

Night keeps the same silhouettes and adds each scene's own light:

![Four scenes by night](media/13-packs-night.png)

---

## Companions

| Companion | Species and silhouette | Coat and accessory | Gait |
| --- | --- | --- | --- |
| **Mochi** | Ginger kitten, round head | Orange tabby, cream chest, red collar and gold bell | Light diagonal trot |
| **Pip** | Tuxedo cat, sleek | Black with white bib and socks, teal collar, gold eyes | Smooth trot |
| **Miso** | Calico cat, fluffy | White base, orange and black patches, pink collar, plume tail | Soft trot |
| **Biscuit** | Shiba Inu puppy | Cream and orange, curled tail, red bandana | Bouncy trot |

| Mochi | Pip | Miso | Biscuit |
| --- | --- | --- | --- |
| ![Mochi](media/characters/mochi.png) | ![Pip](media/characters/pip.png) | ![Miso](media/characters/miso.png) | ![Biscuit](media/characters/biscuit.png) |

All four share `PetSprite`'s quadruped rig. Morphology hooks change ears,
tail, body proportions, and gait; markings, eyes, collar, and bell are data
in `PetCatalog`. Adding a palette swap alone would not count as a companion.

---

## Performance

Measured with the release build at 620 × 30, sitting pose, 600 frames per
sample, on the reference Apple silicon Mac. These are renderer times only,
not total app CPU.

| Pack | Render time |
| --- | --- |
| Cherry Meadow | 0.132 ms/frame |
| Autumn Hollow | 0.114 ms/frame |
| Snowfall Pines | 0.097 ms/frame |
| Seaside Dusk | 0.080 ms/frame |
| Scene switch (two renders + dither) | 0.282 ms/frame |

At 30 fps, the busiest scene spends about 0.6 % of one core in the renderer;
the switch peak is under 1 %. There are no scene image assets and no per-frame
buffers retained, so the pack catalogue does not change the footprint.

The selection path never runs in the 30 fps loop except during the 0.45 s
crossfade. Menu previews are rendered on open at 140 × 30, cached per
scene/companion pair, and never enter the frame loop.

---

## Add a scene

1. Add a case to `SceneID` in `Sources/TouchPetKit/Scenes/SceneCatalog.swift`
   with `displayName` and `compactName`.
2. Add its `SceneStyle` (tagline, accent, preview hour) in
   `SceneCatalog.style(for:)` and its palette grade in
   `SceneCatalog.palette(for:hour:)`.
3. Create `Sources/TouchPetKit/Scenes/YourScene.swift` with
   `drawBackdrop`, `drawGround`, and optional `draw…` ambience/foreground
   functions. Use the shared `Palette`, `Canvas`, `WorldRenderer.wind`, and
   `SplitMix64`; keep the ground at `WorldRenderer.groundTop` (row 24) and
   the cat baseline at row 25.
4. Dispatch the new case in `WorldRenderer.render`: backdrop, ground,
   post-cat ambience, and foreground. The shared sky, sun/moon, stars, cat,
   shadow, particles, and Escape key stay shared.
5. If the hero prop can be shaken, expose its horizontal footprint through
   `WorldRenderer.canopyHitRegion(for:width:)` and draw a burst with
   `CanopyBurst`; Cherry and Autumn are the reference implementations.
6. Run `make test` and `make snapshots`. The catalogue drives the tests, the
   menu previews, and both pack sheets automatically. Review at 1× and 2×;
   the 140 px preview is the narrowest target.

Keep the hero prop out of the cat's centre bubble, keep foreground art below
the paws, and make sure the scene still reads at night without relying on
colour alone.

## Add a companion

1. Add a case to `PetID` in `Sources/TouchPetKit/Characters/PetCatalog.swift`
   with its `displayName`.
2. Add a `PetCharacter` in `PetCatalog.character(for:)`: morphology, fur and
   stripe colours, cream, iris, collar, bell, and outline.
3. If the silhouette is new, extend `CatSprite.Morphology` and the ear/tail/
   body hooks in `PetSprite`. A recolour of an existing rig is not enough.
4. Run `make test`. `PetCatalogTests` renders every pose for every companion;
   `ScenePackTests` renders every scene × companion pair at day and night.
   `make snapshots` writes the sitting sprite and updates the menu previews.

Selections are `WorldSelection(scene:character:)`; captions and the menu
header derive their text from the same catalogue, so a new pack needs no
AppKit code.

---

## Review assets

| Asset | Purpose |
| --- | --- |
| `media/01-day.png` … `media/07-sitting.png` | Cherry Meadow pose and time-of-day sheet |
| `media/08-autumn.png` … `media/10-seaside.png` | Full-width scene reviews |
| `media/11-crossfade.png` | Halfway frame of the ordered-dither switch |
| `media/12-packs-day.png` | 4 × 4 day matrix |
| `media/13-packs-night.png` | 4 × 4 night matrix |
| `media/14-caption.png` | Switch caption at full opacity |
| `media/15-cherry-shake.png` | Four phases of a Cherry Meadow shake |
| `media/16-autumn-shake.png` | Four phases of an Autumn Hollow shake |
| `media/17-pet-poses.png` | All four companions across idle, eight walk phases, sit, sleep, happy, and four run phases |
| `media/18-companions.png` | Standing lineup for all four companions |
| `media/logo.png` | 32 × 32 app mark at 32× |
| `media/logo-wordmark.png` | README lockup |
| `media/packs/` | The exact 140 × 30 menu previews |
| `media/characters/` | Sitting companion sprites at 3× |

`make snapshots` regenerates all of them into `docs/media/`. `make icon`
regenerates `Resources/AppIcon.icns` from the same `Logo` master.
