# AFTERLIGHT Godot smoke tests

## Automated CI checks

The workflow uses Godot 4.3.0 in headless mode.

- [ ] Project imports without script parse errors.
- [ ] Main scene instantiates.
- [ ] Player and valley resource nodes are created.
- [ ] Berry pickup updates inventory and records its pickup ID.
- [ ] Save file stores inventory and collected pickup IDs.
- [ ] A new scene instance restores inventory and does not respawn a collected pickup.
- [ ] A version 1 save loads after the save format is upgraded.
- [ ] Campfire placement rejects insufficient materials without consuming them.
- [ ] A successful campfire craft consumes exactly 3 wood and 2 stone.
- [ ] The placed campfire is restored after loading.
- [ ] Night rest advances the day and sets the clock to 06:00.
- [ ] Rest consumes 18 hunger and 22 thirst, restores stamina and a small amount of health.
- [ ] Day number and time survive save/load.

## Manual checks on the target Windows PC

### Import and launch

- [ ] Import `afterlight/project.godot` without resource errors.
- [ ] Run at 1280x720 using the Compatibility renderer.
- [ ] Confirm the player appears on the service track and the mouse is captured.

### Player controller

- [ ] W/A/S/D moves relative to camera yaw.
- [ ] Mouse movement rotates the view without exceeding vertical limits.
- [ ] Shift drains stamina; stamina regenerates when not sprinting.
- [ ] Space jumps only while grounded.
- [ ] Esc releases the mouse and left click captures it again.
- [ ] Player cannot pass through station walls or nearby tree trunks.

### Survival loop

- [ ] Collect the berry cluster with E.
- [ ] Press 1 and confirm berries decrease while hunger increases.
- [ ] Walk to the pond and press 2; thirst increases.
- [ ] Press 2 away from the pond; no water is consumed.
- [ ] Collect at least 3 wood and 2 stone, aim at open ground and press C.
- [ ] Confirm C does not consume resources when aimed at a wall, tree or invalid surface.
- [ ] Confirm a placed campfire displays an interaction prompt when targeted with the crosshair.
- [ ] Save with F5, restart/load with F9 and confirm the campfire remains in place.
- [ ] Hunger and thirst decrease gradually; health decreases only when either reaches zero.

### Save/load

- [ ] Collect a pickup and press F5.
- [ ] Press F9 and confirm position, inventory and survival values restore.
- [ ] Confirm collected pickups remain absent after loading.
- [ ] Start a fresh run by deleting the save file from the user data directory.

### Performance

- [ ] Walk around the clearing for at least two minutes at 1280x720.
- [ ] Record average FPS and the lowest sustained FPS.
- [ ] Check GPU memory and system RAM use.
- [ ] If performance is below 30 FPS, reduce tree density and shadow distance first.

The automated checks do not validate real GPU performance, mouse feel or visual quality on the user's GT 1030 PC.


## Latest verified automated result — 2 December 2026

- [x] Godot 4.3.0 project import and script parse.
- [x] Main scene and player instantiate.
- [x] Berry pickup updates inventory and records its stable node ID.
- [x] Save/load restores inventory and prevents the collected berry pickup from returning.
- [x] Windows x64 export, artifact upload and preview release.

CI run: https://github.com/skiiesea/MFUA/actions/runs/45685645044

The headless dummy renderer emitted repeated null-mesh messages while the test scenes were being freed, but the smoke test and export both exited successfully. This is recorded for follow-up; graphical runtime behavior still needs checking on the target PC.


## Pending night-cycle validation — 9 December 2026

The rest/day-night changes are committed on `codex/afterlight-godot-night-cycle` and tracked by PR #10. The new smoke-test assertions have not yet been confirmed by a completed Actions run. Do not treat them as passed until the PR check finishes. Target-PC graphics and performance remain manual checks.
