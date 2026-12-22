# Missions for Sniper Elite 4: Axis Invasion Mode

Extra missions for [Axis Invasion Mode (SE4AIM)](https://github.com/adiwrites-stack/SE4AIM).
The [Quality of Life pack](https://github.com/adiwrites-stack/se4-qol) downloads them into the game's `bin\missions\` folder, so there is nothing here to download by hand.

Each mission is only `.json` files: places, wording, objectives and cut lists. A cut list says how to make a spoken line from the player's own copy of the game, so no game audio is held here.

## Layout

- `missions/<id>/`: each mission's files.
- `index.json`: the list the pack reads: each mission's id, version, zip address, size and SHA-256.
- Releases: one zip per mission version, named `<id>-<version>`.

## Missions

| Mission | Version | Needs |
| --- | --- | --- |
| ON THE DOUBLE (`on_the_double`) | 3 | SE4AIM 0.6 or newer; 0.6.10 for the fixed spy line |

## Publishing a mission

1. Put or update the mission in `missions/<id>/`. For a change, raise `version` in its `mission.json`.
2. Run the publish script (it needs the GitHub CLI, signed in):

```powershell
.\publish_mission.ps1 <id>
```

It checks the files, makes the zip, creates the release, updates `index.json`, and commits and pushes.
