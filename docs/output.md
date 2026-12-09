# The output format

What `g4scint` writes, for reading with any HDF5 tool. In Julia, `load(outdir)`
reads all of this into tables with units attached; see the [G4ScintKit.jl
README](https://github.com/kcarloni/G4ScintKit.jl#reading-output).

## The output directory

```
outdir/
├── Data/
│   ├── g4sim.h5              # the HDF5 output (one file per --filenamephrase)
│   ├── geometry.manifest     # the manifest this run used
│   └── inj.data              # per-event injection record (run.sh counts it to skip a finished outdir)
├── Input/                    # generated Run.init + GPS.mac (regenerated each run)
├── log.txt                   # stdout/stderr of the g4scint run
└── run_info.txt              # provenance: argv, G4ScintKit version, git SHAs,
                              #   manifest SHA256, host, date
```

## Layout of the HDF5 file

Each Geant4 run is a group `g4run_<id>` at the root of the file (the first is
`g4run_0`). Inside it, every table is a group whose columns are one dataset
each, all of the same length:

```
g4sim.h5                      # root attribute: format_version
└── g4run_0/
    ├── input/
    │   ├── g4event_id
    │   ├── init_kinetic_energy_MeV
    │   └── …
    ├── particle_hits/
    └── …
```

Every table has a `g4event_id` column. A column whose name ends in a unit
(`_mm`, `_MeV`, `_ns`, `_nm`) holds values in that unit; other columns are
counts, names or dimensionless.

## The tables

| Table | One row per | Columns |
|---|---|---|
| `input` | primary particle | `name`, `pid`, `init_pos_{x,y,z}_mm`, `init_kinetic_energy_MeV`, `init_dir_{x,y,z}` |
| `particle_hits` | event | `edep_MeV`, split into `edep_primaries_MeV` and `edep_secondaries_MeV`; `edep_visible_MeV`, the same deposit after Birks quenching (`edep_MeV` for a material without a Birks constant); `first_hit_time_ns` |
| `optical_photons` | event | Cherenkov, scintillation and WLS photons created by the primary and by secondaries (`n_cerenkov_primary`, …); photons absorbed in fibres, SiPMs and scintillator (`n_absorbed_fibre`, …) |
| `sipm_counts` | event and SiPM | `sipm_name`, `n_absorbed` |
| `sipm_hits` | event and SiPM | `sipm_name`, `n_hits`, `first_hit_time_ns`, `q10_time_ns`, `q90_time_ns` |
| `sipm_photons` | absorbed photon | `sipm_name`, `time_ns`, `wavelength_nm` |
| `sipm_digi_summary` | event and g4sipm SiPM | `sipm_name`, `n_photon`, `n_thermal`, `n_crosstalk`, `n_afterpulse` |
| `sipm_trace` | event and g4sipm SiPM | `sipm_name`, `t_min_ns`, `t_max_ns`, `time_bin_width_ns`, `trace` |
| `sipm_avalanches` | cell avalanche contributing to a trace | `sipm_name`, `time_ns`, `weight`, `cause`, `cell_id` |

`sipm_name` is the `name=` of the manifest's `SIPM` line, so rows from different
SiPMs in one geometry can be told apart. `sipm_counts` includes SiPMs that
absorbed nothing, with zeros.

The last four tables are written only in some runs:

- **`sipm_photons`** is written with `--writesipmphotons true`, which needs
  optical photon tracking (`--trackphotons true`). Only GODDeSS photon detectors
  (`SIPM` lines without a `model=`) are recorded, before any PDE is applied, so
  a PDE can be applied afterwards. Its rows per event and SiPM add up to
  `sipm_counts.n_absorbed`. With the option on, the table is written even if it
  has zero rows.
- **`sipm_digi_summary`** and **`sipm_trace`** are written for g4sipm SiPMs, the
  `SIPM` lines with a `model=`. `sipm_digi_summary` counts each SiPM's cell
  triggers per event by cause.
- **`sipm_trace.trace`** is a two-dimensional dataset, one row per table row,
  holding the SiPM's output in photoelectrons with the baseline subtracted: one
  fully recharged cell's pulse peaks near 1. Each trace is a window of up to
  512 ns (`--tracelength`) that starts 100 ns (`--tracepre`) before the rising
  edge of the trace's largest pulse; `t_min_ns` and `time_bin_width_ns` give its
  time axis. Rows shorter than the longest are zero-padded. Converting a trace
  to current needs the SiPM model's gain at its overvoltage, which
  `sipm_current` in G4ScintKit.jl supplies.
- **The trace is the SiPM's own output, with no readout.** For the `.properties`
  models, each fired cell adds a pulse whose fall time is the microcell recharge
  time. A load slows that fall, because a fired cell's recharge current also
  flows through the load to charge the SiPM's other cells. A measured waveform
  includes the slower fall, so you should add it to a trace before comparing the
  two; `sipm_readout` in G4ScintKit.jl does so for a resistive load. A circuit
  simulation that models the SiPM as a single branch (its cells' combined quench
  resistance, R_q/N for N cells, in series with their combined capacitance,
  C_cells) takes the trace, converted to current with `sipm_current`, as its
  source; one that models each cell takes the avalanches in `sipm_avalanches`
  instead. Note that some SiPM models inherited from upstream G4SiPM have pulse
  shapes which were fitted to oscilloscope traces and may already include the
  readout they were measured with.
- **`sipm_avalanches`** is written with `--writesipmavalanches true`, for g4sipm
  SiPMs. Each row is one cell's avalanche. The rows for one event and SiPM are
  the sources of the trace in that `sipm_trace` row: every avalanche inside the
  trace window, plus those up to 5 pulse fall times (the model's
  `voltageTrace-tauFall`) before the window starts, whose tails reach into it.
  `weight` is the avalanche's charge in units of one fully recharged cell's,
  less than 1 when the cell had not fully recharged. `cause` says what set it
  off: 1 a photon, 2 thermal (a dark count), 3 crosstalk from a neighboring
  cell's avalanche, 4 an afterpulse of the same cell. With the option on, the
  table is written even if it has zero rows.

## Format version

The file's root attribute `format_version` records the layout; the current
version is 2. `HDF5Writer.hh` lists what each version changed, and the
[CHANGELOG](../CHANGELOG.md) says which G4ScintKit release introduced it.
`g4scint` refuses to add a run to a file that holds another version, so write
to a new output directory after upgrading.

## Reading without Julia

Any HDF5 library works. In Python, with `h5py`:

```python
import h5py

with h5py.File("outdir/Data/g4sim.h5", "r") as f:
    print(f.attrs["format_version"])
    hits = f["g4run_0/sipm_hits"]
    names = hits["sipm_name"].asstr()[:]
    n_hits = hits["n_hits"][:]
```
