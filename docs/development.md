# Development notes

Notes for working on G4ScintKit itself rather than using it. The top-level
[README](../README.md) covers building and running.

## Switching Geant4 versions

Build trees are scoped by Geant4 version — `build/g4-<version>/` and
`g4sipm/build/g4-<version>/` — so several versions coexist and switching
between them does not invalidate the other's build. If your installs follow
the layout `$GEANT4_ROOT/<version>/`, select one per command:

```bash
GEANT4_VERSION=11.4.0 bash_scripts/1_setup.sh
GEANT4_VERSION=11.4.0 bash_scripts/2_compile.sh
```

Set `GEANT4_ROOT` (and the default `GEANT4_VERSION`) in your `setup_paths.sh`.
For an install that does not follow that layout, set `GEANT4_INSTALL_DIR` to
the prefix directly — it takes precedence.

## Physics baselines

`bash_scripts/4_baseline.sh` runs a fixed set of reference geometries at a
fixed seed and writes `summary.json` with per-event photon yields, absorption
locations and the primary's energy deposit. Run it before and after a change —
a new Geant4 version, a material file, a physics setting — and diff the
summaries to see whether, and where, the physics moved.

```bash
bash_scripts/4_baseline.sh            # ~13 min, writes output/baseline_g4-<version>/
bash_scripts/4_baseline.sh --quick    # 10x fewer events, for a smoke test
```

Reference numbers for Geant4 10.6.0 and 11.4.0 are committed in
`test_data/baselines/`.

Everything that affects the numbers is pinned inside the script, because a
baseline is only meaningful if the comparison run uses identical settings.
Note in particular that `multi_bar.manifest` has a 1 mm gap on the `x=0` axis:
the script offsets the beam onto the center of bar 3, and injecting at the
default `x=0` instead passes straight through and records nothing at all.

The no-tracking runs are not redundant with the tracking ones — they are ~70x
faster and exercise geometry and energy deposition only, so if a discrepancy
appears in the tracking runs alone it is in optical transport rather than in
the geometry or the primary interaction.
