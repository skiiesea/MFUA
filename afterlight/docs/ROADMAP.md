# AFTERLIGHT development roadmap

## Godot 4 prototype foundation

- [x] Godot 4 project configured for Compatibility rendering.
- [x] First-person movement, mouse look, sprint and jump.
- [x] Procedural valley blockout with forest, service track, pond and Station 04.
- [x] Basic collision for ground, station walls and nearby tree trunks.
- [x] Resource pickup interaction for wood and stone.
- [x] Berry pickup, food consumption and pond drinking.
- [x] Hunger, thirst, health and stamina values with HUD.
- [x] Version 1 save/load for player state, inventory and collected pickup IDs.
- [x] Import and headless scene/save smoke test on CI.
- [ ] Manual graphics/input smoke test on the target PC.
- [ ] Measure average and lowest FPS at 1280x720 on the GT 1030.

## First campfire loop

- [ ] Add item definitions and simple inventory capacity rules.
- [x] Add a campfire recipe (3 wood + 2 stone).
- [x] Place the campfire in front of the player only when the ray hits the open valley ground.
- [x] Add a low-cost emissive flame, one shadowless point light and an interaction prompt.
- [x] Save and restore placed campfire positions.
- [x] Test insufficient-material rejection and exact resource consumption on successful placement.
- [ ] Add a rest interaction and balance its survival costs.

## World systems

- [ ] Day/night cycle with low-cost lighting changes.
- [ ] Weather states and restrained rain/fog effects.
- [ ] Audio ambience, footsteps and interaction sounds.
- [ ] Versioned save migration as new systems are added.

## Story and expansion

- [ ] Radio receiver and first signal event.
- [ ] Exploration notes and environmental storytelling.
- [ ] Additional valley locations and research sites.
- [ ] New regions built as separate, streamable scenes.


## Latest verified CI milestone

- Godot 4.3.0 Compatibility project import passed.
- Scene/save smoke test passed: berry pickup, inventory persistence and collected-pickup restoration.
- Windows x64 export, artifact upload and preview release passed.
- Target-PC graphics, controls and 30 FPS performance are still unverified.
