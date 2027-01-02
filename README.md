# Animal Sanctuary

Hurt and lost wild animals arrive at your gate. Watch how each one behaves, work out what it needs, and care for it until it is strong. Then open the gate: an empty pen is a success, and every animal you free makes the sanctuary grow. Grow from a backyard to a wild reserve, and protect four wild places for good.

A BanianTree Games project, made with Godot 4.7.2. See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) for what is done and what is not.

## Play and change it
Open the folder in Godot 4.7.2 and press Play, or use a Codespace. Space looks at the next animal, 1 to 5 switch tabs. A switches the autopilot, S changes the speed. Drag, or use the left and right arrows, to turn the 3D view.

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
godot --headless --path . res://tests/smoke.tscn
```

- Rules: `scripts/game.gd`. Picture area: `scripts/stage.gd`. Screen: `scripts/main.gd`.
- Numbers: `configurations/game.json`. Texts: `localization/en.json`.
- 3D models are made by `tools/build_models.py` (Blender, `-b --factory-startup -P`) into `assets/models.bin`. Pictures for cards are cut by `tools/build_art.py`, sounds are made by `tools/build_audio.py`.
- The shared code in `addons/bt_engine` is copied from [baniantree-game-engine](https://github.com/tgopinath1992/baniantree-game-engine) by `tools/sync_engine.sh`. Do not edit it here.

Every push is tested and built in the cloud. Code and art are all rights reserved, see [LICENSE](LICENSE) and [ASSET_LICENSES.md](ASSET_LICENSES.md).
