# G4ScintKit

A Geant4 toolkit for simulating plastic-scintillator detectors read out by
wavelength-shifting fibres and SiPMs.

It is built in three layers:

- **GODDeSS** and **G4SiPM** supply the optical physics primitives —
  scintillator tiles, reflective wrappings, fibres, optical couplings, SiPM
  response.
- **`g4scint`** (in `g4scintkit/`) is a single generic Geant4 application. It
  builds whatever geometry a *manifest* describes and writes event-level HDF5.
  Thus, you typically don't need to write new C++ for a new detector design. :-)
- **`G4ScintKit.jl`** is an optional Julia front-end that generates manifests
  from high-level detector specifications, and reads the HDF5 output back.

The geometry manifest is the geometry input to `g4scint`. It is a flat text file
listing every scintillator, fibre, wrapping and photon detector to place, in
placement order. The manifest is the only way to define geometry, and it is also
where the Julia layer hands off to the C++ one.

Because a manifest is plain text and fully determines the detector, the
simulation is usable from C++ and bash alone. Manifests are also small and
portable — material paths are recorded relative to the GODDeSS package root,
not to any one machine — so a detector design can be committed to version
control and shared, and every run records the SHA256 of the manifest it used.

The Julia interface is the practical way to generate manifests for new designs.
Hand-writing a manifest is entirely reasonable for a simple geometry (see
docs/manifest_format.md), but it gets demanding as designs grow: placement order
is load-bearing, fiber routing means solving for bend angles and axes, and the
optical coupling has to be placed against the right volume. `G4ScintKit.jl`
smooths the process for you by handling the routing and checking the result for
fibre clashes and volume overlaps before you ever launch Geant4.

This package builds upon the following work:
- [GODDeSS](https://git.rwth-aachen.de/3pia/forge/goddess-package) -- Geant4
  simulation package for scintillator based detectors, originally written by
  Erik Dietz-Laursonn.
- [G4SiPM](https://github.com/ntim/g4sipm) -- Geant4 simulation toolkit for
  silicon photomultipliers, originally written by Tim Niggemann.


## Layout

This repository is a bundle. Three of its subdirectories are git submodules —
pinned here at known-good commits. Cloning recursively (see [Setup](#setup))
gets all of them at the right versions.

| Directory | What it is | Separate repo? |
|---|---|---|
| `goddess-package/` | GODDeSS C++ library: scintillator, fibre, wrapping and photon-detector primitives | yes — [kcarloni/goddess-package](https://github.com/kcarloni/goddess-package) |
| `g4sipm/` | G4SiPM C++ library: SiPM response and digitization | yes — [kcarloni/g4sipm](https://github.com/kcarloni/g4sipm) |
| `G4ScintKit.jl/` | Julia package: manifest representation, geometry checks, fibre routing, builder helpers, run wrappers, HDF5 readers | yes — [kcarloni/G4ScintKit.jl](https://github.com/kcarloni/G4ScintKit.jl) |
| `g4scintkit/` | The Geant4 application itself: builds `g4scint`, the generic manifest interpreter + HDF5 writer. Also holds `examples/` | no — lives in this repo |
| `bash_scripts/` | Build and run helpers | no |
| `docs/` | Geometry-manifest format reference, placement rules, and development notes | no |


### Note: The two C++ libraries are forks of older (not maintained) packages

`goddess-package/` and `g4sipm/` are forks carrying fixes this project depends
on, so they are **not interchangeable with their upstreams**:

- GODDeSS is originally the work of Erik Dietz-Laursonn (RWTH Aachen) and is
  licensed CC BY-NC-SA 3.0. See
  [`goddess-package/ATTRIBUTION.md`](goddess-package/ATTRIBUTION.md) for the
  full provenance — what is upstream, what was inherited from elsewhere, and
  what was changed locally — plus the license terms.
- G4SiPM is originally the work of Tim Niggemann and is licensed GPLv3.

Do not repoint either submodule at its upstream; see
[Troubleshooting](#troubleshooting) for what breaks if you do.

## Prerequisites

### For the C++ build

- **Geant4 11.0 or newer**, built and installed somewhere on disk; developed
  against 11.4. For Geant4 10.x, clone the `geant4-10.6-final` tag instead (add
  `--branch geant4-10.6-final` to the clone in [Setup](#setup)). The build
  expects Geant4's UI and visualization drivers; if yours was built without
  them, see [Troubleshooting](#building).
- **CMake** ≥ 3.5.
- **Boost** ≥ 1.50 — the `regex`, `program_options`, `date_time` and
  `filesystem` components. The application itself only needs `regex`, but
  g4sipm requires all four, so install the lot.
- **HDF5** with C++ bindings.
- **zlib**.
- **doxygen**, but only if you build the default `all` target.
  `bash_scripts/2_compile.sh` builds the `g4scint` target specifically and does
  not need it; a bare `make` does.

CLHEP ships with Geant4 and does not need installing separately. **ROOT and
SQLite are not required**, even though g4sipm's own README assumes them — this
bundle configures g4sipm with `-DWITH_ROOT=OFF -DWITH_SQLITE=OFF`.

### Additionally, for the Julia layer

- **Julia** ≥ 1.12 — `G4ScintKit.jl`'s `[compat]` stdlib bounds require it.

Skip this if you only intend to drive the simulation from manifests.

## Setup

```bash
# 1. Clone with submodules
git clone --recurse-submodules https://github.com/kcarloni/G4ScintKit.git
cd G4ScintKit

# 2. Point at your Geant4 install — either:
#    (a) export it in your shell (recommended)
export GEANT4_INSTALL_DIR=/path/to/your/geant4-install
#    (b) or copy the example and edit the two lines at the top:
cp bash_scripts/setup_paths.sh.example bash_scripts/setup_paths.sh
#       (the live setup_paths.sh is gitignored, so it is yours to keep)

# 3. Configure + build
bash_scripts/1_setup.sh      # cmake — builds g4sipm if needed, then g4scintkit
bash_scripts/2_compile.sh    # make g4scint

# 4. Smoke test — runs a bundled example geometry, no Julia needed
bash_scripts/run_test.sh --nevents 10
```

Comments:

- On step 2: Every script here sources `bash_scripts/setup_paths.sh`, falling
  back to `setup_paths.sh.example` when you have not made your own copy. That
  file sets `GEANT4_INSTALL_DIR` only if it is not already set, which is why
  exporting it in your shell is enough — you do not have to create
  `setup_paths.sh` at all. Everything else it needs it derives from its own
  location, so there is nothing further to edit.

- After step 3 you should have `build/g4-<version>/g4scintkit/g4scint` as an
  executable.

- If step 4 prints a scintillation-photon count, the whole chain works and you
  can go to [C++ only execution](#c-only-execution).

For keeping builds against several Geant4 versions side by side, and for the
physics baselines that check whether a change moved the results, see
[`docs/development.md`](docs/development.md).

### Rebuilding from scratch

Only needed for a genuinely corrupt CMake cache, or to reclaim space:

```bash
bash_scripts/3_wipe_build.sh --list     # show what exists
bash_scripts/3_wipe_build.sh 11.4.0     # wipe just that version
bash_scripts/3_wipe_build.sh            # wipe everything
bash_scripts/1_setup.sh
bash_scripts/2_compile.sh
```

## C++ only execution

Everything in this section needs **no Julia**, only the built `g4scint` binary,
bash. The geometry comes from a manifest file; five working manifests ship with
this repo.

### Running

The wrapper scripts set up the environment for you and work from any shell:

```bash
# batch run into an output directory
bash_scripts/run_test.sh --manifest g4scintkit/examples/single_bar.manifest --nevents 10

# same geometry, opened in the Geant4 visualizer
bash_scripts/run_visu.sh --manifest g4scintkit/examples/single_bar.manifest
```

`run_test.sh` defaults to `single_bar.manifest` if you pass no `--manifest`, so
a bare `bash_scripts/run_test.sh --nevents 10` is the quickest check that the
build works. It always writes to `output/test/`, wiping it first.

To choose your own output directory, call `run.sh` directly. It needs the
environment variables that `setup_paths.sh` exports, so source that first:

```bash
source bash_scripts/setup_paths.sh

bash g4scintkit/run.sh \
    --outdir   output/single \
    --manifest g4scintkit/examples/single_bar.manifest \
    --nevents  10
```

Useful flags — `bash g4scintkit/run.sh --help` lists them all, and every
long option accepts either `--flag value` or `--flag=value`:

| Flag | Meaning |
|---|---|
| `--manifest <file>` | Geometry. Required; there is no default |
| `--outdir <dir>` | Where output goes. Re-running against a directory that already holds the requested events does nothing; one holding fewer is refused, so delete it to rerun |
| `--nevents <N>` | Event count. `0` means interactive/visualizer |
| `--injparticle <name>` | `mu-`, `e-`, `gamma`, … (default `mu-`) |
| `--injenergy "<E unit>"` | e.g. `"3 GeV"` (default). Keep the quotes — the value contains a space |
| `--injpos "<x y z unit>"` | Center of the injection plane, in world coordinates (default `"0 200 0 mm"`) |
| `--injdir "<x y z>"` | Injection direction (default `"0 -1 0"`) |
| `--trackphotons true\|false` | Track optical photons (default `false`). While off, the SiPM records nothing — scintillation photons are counted but not propagated — and turning it on is ~70× slower |
| `--writesipmphotons true\|false` | Also write `sipm_photons`, one row per photon absorbed in a SiPM, so a PDE can be applied afterwards (default `false`; ~55 bytes per photon). Needs `--trackphotons true`; see [the output format](docs/output.md) |
| `--writesipmavalanches true\|false` | Also write `sipm_avalanches`, one row per cell avalanche that contributes to a trace (time, charge, cause), the source a circuit model of the SiPM's individual cells needs (default `false`); see [the output format](docs/output.md) |
| `--tracelength <ns>`, `--tracepre <ns>` | Length of each SiPM trace written, and how far before its rising edge it starts (defaults `512` and `100`). Longer traces keep more of a slow readout's tail; see [the output format](docs/output.md) |
| `--seed <int\|clock>` | Random seed (default `12345`), so runs are reproducible by default |
| `--dryrun` | Write and print `Run.init`, `GPS.mac` and `run_info.txt`, then exit without simulating |

`g4scint` runs single-threaded (plain `G4RunManager`, not the multithreaded
one), so scale up by running independent jobs rather than by threading.

### The bundled geometries

Every bundled geometry is thin in y and centered on the origin, and the default
beam comes straight down from `y = +200 mm` at `x = 0`. Two of them need the
beam moved to hit any scintillator:

| File | What it is | Aim the beam with |
|---|---|---|
| `single_bar.manifest` | one bar, two WLS fibres to a shared SiPM | default |
| `single_bar_g4sipm.manifest` | the same bar, read out by a G4SiPM model (Hamamatsu S12573) | default |
| `multi_bar.manifest` | four bars, fibres bundled to one SiPM | `--injpos "25.25 200 0 mm"` (the default threads a 1 mm gap between bars) |
| `ring_4sipm.manifest` | ring tile, four SiPMs on its rim | `--injpos "150 200 0 mm"` (the default goes through the hole) |
| `block_short_end.manifest` | block, one SiPM on its end face | default |

A muon that crosses a bar reports `primaryParticle_PathLength/mm: 9.5`, the bar
thickness, and some tens of thousands of scintillation photons. The manifests
are generated from the Julia designs in `G4ScintKit.jl/examples/designs/`.

### Writing your own geometry

See [`docs/manifest_format.md`](docs/manifest_format.md) for the format, a
verified minimal example to copy, and important rules to follow.

## Julia based execution

`G4ScintKit.jl` generates manifests from high-level detector designs. A design
is a `DetectorSpec`: a struct of physical parameters with units attached (bar
dimensions, materials, fibre and SiPM choices), which `build_manifest(spec)`
turns into a manifest. Along the way the package solves the fibre-routing
geometry, and `check_geometry` looks for fibre clashes and scintillator
overlaps, which Geant4 would otherwise simulate without complaint. Varying a
bundled design is a matter of keyword arguments:

```julia
using Pkg; Pkg.activate("G4ScintKit.jl")
using AstroParticleUnits, G4ScintKit

include("G4ScintKit.jl/examples/designs/21_single_bar.jl")
spec = SingleBarSpec(scint_thickness = 2u"cm", wrap_material = "teflon")
outdir = run_simulation(spec; outdir = "output/single_bar_test", nevents = 10)
```

The [G4ScintKit.jl README](https://github.com/kcarloni/G4ScintKit.jl) covers
setting up the Julia environment, the bundled designs and their parameters,
choosing materials and SiPM models, and writing a new design.

## Reading output

After a run, `outdir` holds the HDF5 output under `Data/`, together with
`log.txt` (the run's console output) and `run_info.txt` (its provenance:
arguments, versions, git SHAs and the manifest's SHA256). The HDF5 file holds
tables such as the energy deposited per event (`particle_hits`), the photons
absorbed per event and SiPM (`sipm_counts`) and, for G4SiPM models, each SiPM's
trace (`sipm_trace`). [`docs/output.md`](docs/output.md) describes every table
and column, and how to read them with any HDF5 library.

In Julia, `load(outdir)` reads everything into tables with units attached; see
[Reading output](https://github.com/kcarloni/G4ScintKit.jl#reading-output) in
the G4ScintKit.jl README.

## Troubleshooting

These are grouped by where things go wrong, and updated as new issues
emerge. :-)

### Cloning and submodules

- **First-time clone is missing submodules** —
  `git submodule update --init --recursive`.
- **Never repoint `goddess-package/` or `g4sipm/` at their upstreams.** Both
  forks carry fixes this project depends on. Upstream g4sipm reintroduces a
  use-after-free in `MaterialFactory` that segfaults on `/run/beamOn` as soon as
  any `SIPM` line names a `model=`; upstream GODDeSS loses the `G4Fibre`
  out-of-range guard and the bounding-box pre-filter that makes placing many
  fibres tractable. Both upstreams are unmaintained, so these will not be fixed
  there.

### Building

- **`make` fails complaining about doxygen** — the default `all` target builds
  the GODDeSS documentation. Build the application target instead:
  `bash_scripts/2_compile.sh`, or `make g4scint`.
- **CMake cannot satisfy `find_package(Geant4 REQUIRED ui_all vis_all)`** —
  your Geant4 was built without UI/visualization drivers. Configure with
  `-DWITH_GEANT4_UIVIS=OFF`; batch runs are unaffected, but you lose
  `run_visu.sh`. g4sipm asks for the same drivers and takes the switch through
  its own variable, `G4SIPM_UIVIS=OFF`.
- **Link or runtime errors after switching Geant4 versions** — you are almost
  certainly carrying a stale `libg4sipm` built against the old Geant4. See
  [Rebuilding from scratch](#rebuilding-from-scratch).

### Environment

- **`setup_paths: '<dir>' does not look like the G4ScintKit root`** — the
  script could not work out its own location. Set the root explicitly:
  `export G4SCINTKIT=/path/to/G4ScintKit`, then source it again.
- **`manifest: material path '...' is relative, but the GODDESS environment
  variable is not set`** — source `bash_scripts/setup_paths.sh` before running
  `g4scint` or `run.sh` directly. The wrapper scripts in `bash_scripts/` do
  this for you.
- **`DetectorConstruction: --manifest is required`** — geometry is never
  optional and there are no built-in setups. Pass a manifest; see
  [the bundled geometries](#the-bundled-geometries).

### Simulation

- **`primaryParticle_PathLength/mm: nan`** — the
  beam missed the scintillator entirely. Check `--injpos` against your bar
  positions; a gap between bars sitting on the beam axis deposits exactly
  nothing. The multi-bar example has one at x = 0.
- **Energy deposits look fine, but `in SiPM: 0` and `WLS photon: 0`** — this is
  the *expected* result with the default settings, not a fault. Optical photon
  tracking is off unless you ask for it (`--trackphotons` defaults to `false`),
  so scintillation photons are counted where they are created but never
  propagated down the fibre. Pass `--trackphotons true` to see SiPM hits.
  Expect it to be far slower — roughly 70× in a single-bar test (0.8 s vs 57 s
  for 20 events) — which is why it is off by default.
- **Construction aborts with `G4Exception : InvalidSetup` from
  `G4OpticalCoupling`** — a fibre ends inside its mother volume while the SiPM
  sits beyond that end, leaving the optical coupling nowhere to be placed. The
  message names the three volumes that disagree. Extend the fibre's `end` past
  the face being read out and put the SiPM just beyond it.
