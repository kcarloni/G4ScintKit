# Changelog

G4ScintKit (the `g4scintkit` C++ application and the `G4ScintKit.jl` package)
shares one version, kept in `VERSION` and in `G4ScintKit.jl/Project.toml`. While
the version is 0.x, a change that breaks existing scripts, manifests or output
readers bumps the minor number (0.1 → 0.2).

The HDF5 output layout has its own integer version, the `format_version`
attribute on every output file; `HDF5Writer.hh` lists what each one changed.
`load` reads the current version and the ones before it.

## Unreleased

### Fixed

- `run.sh` on an `--outdir` that already holds output. Its resume check read
  `ControlData/inj.data`, which no longer exists (output moved to `Data/`), so
  it never found the earlier events and ran them all again; the HDF5 writer
  then skipped the new run, because its `g4run_0` group already existed, so
  the run's events were lost. Topping up cannot work, since a second run would
  repeat the run ID, so `run.sh` now does nothing for an `--outdir` that holds
  the requested events and refuses one that holds fewer.

### Added

- `particle_hits.edep_visible_MeV`: the scintillator deposit after Birks
  quenching (Geant4's `G4EmSaturation`, with the material's Birks constant),
  summed over the same steps as `edep_MeV`. Computed whether or not
  scintillation is simulated. A new column that older readers can ignore, so
  the format version stays 2.

- `sipm_readout`: the slower fall a resistive load gives a SiPM's pulses,
  since the load must also recharge the SiPM's cell capacitance (keyword
  `C_cells`, by default the datasheet terminal capacitance). Applied to a
  `sipm_current` trace, it lets a simulated trace be compared with a measured
  waveform.
- `sipm_summary` shows the single-cell pulse's rise and fall times
  (`pulse_rise`, `pulse_fall`).
- `run.sh --writesipmavalanches`: a new output table, `sipm_avalanches`, with
  one row per g4sipm cell avalanche that contributes to a trace (time, weight,
  cause, cell), the source for a circuit model of the SiPM's individual cells.
  `load` gives its `cause` as a symbol from `SIPM_AVALANCHE_CAUSES`, and each
  row the SiPM's `model` and `overvoltage`. An optional table, so the format
  version stays 2.
- `run.sh --tracelength`, `--tracepre`: the SiPM trace window's length and
  pre-trigger time, in ns, which were fixed at 512 and 100. G4ScintKit.jl
  passes them through, as in `run_simulation(spec; tracelength = 1u"μs")`.

## 0.2.0 — 2026-12-04

### Breaking

- Output format version 2. The trace group `sipm_voltage_trace` (column
  `voltages_V`) is now `sipm_trace` (column `trace`), in photoelectrons for
  every SiPM model. `sipm_hits`, `sipm_digi_summary` and `sipm_trace` have one
  row per event and SiPM, labeled `sipm_name`; `sipm_hits` used to merge all
  SiPMs. `load` still reads version-1 output (see
  `G4ScintKit.jl/src/output/legacy.jl`), but g4scint refuses to append to a
  version-1 file.
- `load(...).sipm_trace` replaces `sipm_voltage_trace`, and each row carries the
  SiPM's `model` and `overvoltage`. `SipmModelInfo` no longer has `trace_units`.
- The bundled example designs are renamed and numbered: `11_block`, `12_ring`,
  `21_single_bar` (was B3) and `22_multi_bar` (was B4).
- The `bcf92-*` material keys point at the pre-XL BCF-92 files, now under
  `Fibre/legacy/` and marked superseded by `bcf92xl-r-sc`.

### Changed results

- WLS dye absorption follows Beer–Lambert in all current fibre files, and the
  Kuraray Y-11 decay time is the measured 7.2 ns.
- G4SiPM crosstalk is drawn as Bernoulli trials per neighbor. `RandBinomial`
  returned zero crosstalk for every draw below ~0.8 % crosstalk probability.
- The onsemi MicroFC-60035 operating parameters are corrected, and the Hamamatsu
  S13360-6025PE file is rewritten.

### Added

- Ring scintillator tiles (`shape = :ring`) and SiPMs read directly off a
  scintillator; `BlockSpec(sipm_end = :top)`.
- `sipm_counts` (absorbed photons per event and SiPM) and, with
  `--writesipmphotons true`, `sipm_photons` (one row per absorbed photon).
- Optional per-fibre diameter in manifests and builders.
- `run.sh --noscintillation`.
- Materials: Eljen EJ-200, YS-2, BCF-91AXL, BCF-92XL, BCF-9929AXL and EJ-180.
- `.properties` SiPM models: onsemi MicroFC-60035, Hamamatsu S13360-6025PE,
  S13360-6075PE and S14160-6050HS, with an `overvoltage=` on manifest SIPM
  lines, `add_sipm!(...; overvoltage)` and `run_simulation(...; overvoltage)`.
- `sipm_charge_per_pe` and `sipm_current` (photoelectron trace → SiPM current).
- Browsing: `list_materials`, `list_sipm_models` and `sipm_summary`, with
  `status` (reviewed / upstream / superseded) and `available` columns.
- `run_info.txt` records the G4ScintKit version.

## 0.1.0 — 2026-09-16

The first versioned state: what was on GitHub before 0.2.0 (Geant4 11.4 by
default).
