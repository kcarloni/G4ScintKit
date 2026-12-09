#!/bin/bash
#
# run.sh — generic g4scint launcher.
#
# Translates a small set of --flag arguments into a Geant4 init file and a
# GPS macro under $OutputDirectory/Input/, then runs the g4scint binary.
# Geometry is supplied via --manifest (required).
#
# Re-running on an --outdir that already holds the requested events does
# nothing; re-running on one that holds fewer is refused (delete it to rerun),
# because a second run there would lose its events (see the check below).
#
# Requires the env vars BUILDDIR (location of the g4scint binary) and GODDESS
# (path to the goddess-package checkout) to be set — see bash_scripts/setup_paths.sh.

set -eo pipefail

# Capture original argv before parsing — used by --help, --dryrun, and the
# provenance file.
ALL_ARGS=("$@")

usage() {
    cat <<'EOF'
Usage: run.sh --outdir <dir> --manifest <file> [options...]

Required:
  --outdir <dir>            Output directory (created if missing). Re-running
                            against an outdir that already holds the requested
                            events does nothing; one holding fewer is refused.
  --manifest <file>         Geometry manifest file (produced by G4ScintKit.jl
                            or hand-written).

All long options accept either `--flag value` or `--flag=value`.

Run settings:
  --nevents <N>             Number of events (default: 1; 0 = interactive/visu).
  --trackphotons true|false Track optical photons (default: false).
  --noscintillation true|false
                            Inactivate the Scintillation and Cerenkov processes
                            (default: false). For energy-deposit-only runs:
                            with --trackphotons false the photons are still
                            created and then killed, which dominates run time.
                            GPS source only (not with --particlelist).
  --writesipmphotons true|false
                            Write one HDF5 row (sipm_photons) per photon
                            absorbed in a SiPM, with time and wavelength
                            (default: false). Requires optical photon tracking
                            (--trackphotons true). Applies only to SiPMs
                            without a G4SiPM model= (GODDeSS ideal
                            photodetector): photons before any PDE.
  --writesipmavalanches true|false
                            Write one HDF5 row (sipm_avalanches) per SiPM
                            cell avalanche that contributes to a trace (in
                            its window, or up to 5 pulse fall times before
                            it), with its time, weight, cause and cell
                            (default: false).
                            Applies only to SiPMs with a G4SiPM model=.
  --seed <int|clock>        Random seed; "clock" derives from system time
                            (default: 12345).
  --runid <int>             Run ID counter override.
  --filenamephrase <s>      Phrase inserted into the HDF5 filename.
  --quiet true|false        Suppress per-event console output (default: false).

SiPM traces (g4sipm SiPMs, HDF5 group sipm_trace):
  --tracelength <ns>        Length of each trace window, in ns; "1000" and
                            "1000 ns" both work (default: 512).
  --tracepre <ns>           How long before the trace's rising edge the window
                            starts, in ns (default: 100).

Injection (General Particle Source):
  --injparticle <name>      e.g. "mu-", "e-", "gamma" (default: "mu-").
  --injenergy <"E unit">    e.g. "3 GeV" (default: "3 GeV"). The value has a
                            space in it, so quote it -- both --injenergy "3 GeV"
                            and --injenergy="3 GeV" work, but an unquoted
                            --injenergy=3 GeV is split by the shell and fails.
  --injpos "<x y z unit>"   Plane center (default: "0 200 0 mm").
  --injdir "<x y z>"        Surface normal direction (default: "0 -1 0").
  --injthetamin / --injthetamax / --injphimin / --injphimax  "<angle unit>"
  --injrectw / --injrectlen "<dim unit>"   Injection plane size.

Particle list source (overrides GPS):
  --particlelist <csv>      CSV of arbitrary primaries (see C++ Help()).

SiPM:
  (Per-SiPM g4sipm model selection now lives in the manifest's SIPM
   `model=<alias>` field; see G4ScintKit.jl SIPM_MODELS.)

Meta:
  --help, -h                Show this message and exit.
  --dryrun                  Generate Run.init + GPS.mac + run_info.txt, then
                            print them and exit without launching g4scint.
EOF
}

# defaults
NumberOfEvents="1"
NeventsSet=false
TrackOpticalPhotons="false"
WriteSipmPhotons="false"
WriteSipmAvalanches="false"
ParticleListFile=""
ManifestFile=""

FilenamePhrase=""
RunID=""
Seed="12345"
Quiet="false"
NoScintillation="false"
DryRun="false"
TraceLength=""
TracePre=""

Inj_Particle="mu-"
Inj_Energy="3 GeV"

Inj_Center="0 200 0 mm"
Inj_Direction="0 -1 0"
Inj_ThetaMin="0 deg"
Inj_ThetaMax="0 deg"
Inj_PhiMin="0 deg"
Inj_PhiMax="0 deg"
Inj_Rectangle_Width="0 mm"
Inj_Rectangle_Length="0 mm"

OutputDirectory=""

# ===============================================

# Normalize `--key=value` into two tokens so the case loop below only
# needs to handle the separate-token form. Long options only.
_normalized=()
for _a in "$@"; do
    case "$_a" in
        --*=*) _normalized+=("${_a%%=*}" "${_a#*=}") ;;
        *)     _normalized+=("$_a") ;;
    esac
done
set -- "${_normalized[@]}"
unset _normalized _a

# Parse named arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)      usage; exit 0 ;;
        --dryrun)       DryRun="true"; shift ;;
        # run settings
        --outdir)       OutputDirectory="$2"; shift 2 ;;
        --filenamephrase) FilenamePhrase="$2"; shift 2 ;;
        --runid)        RunID="$2"; shift 2 ;;
        --nevents)      NumberOfEvents="$2"; NeventsSet=true; shift 2 ;;
        --trackphotons) TrackOpticalPhotons="$2"; shift 2 ;;
        --writesipmphotons) WriteSipmPhotons="$2"; shift 2 ;;
        --writesipmavalanches) WriteSipmAvalanches="$2"; shift 2 ;;
        # injection
        --injparticle)  Inj_Particle="$2"; shift 2 ;;
        --injenergy)    Inj_Energy="$2"; shift 2 ;;
        --injpos)       Inj_Center="$2"; shift 2 ;;
        --injdir)       Inj_Direction="$2"; shift 2 ;;
        --injthetamin)  Inj_ThetaMin="$2"; shift 2 ;;
        --injthetamax)  Inj_ThetaMax="$2"; shift 2 ;;
        --injphimin)    Inj_PhiMin="$2"; shift 2 ;;
        --injphimax)    Inj_PhiMax="$2"; shift 2 ;;
        --injrectw)     Inj_Rectangle_Width="$2"; shift 2 ;;
        --injrectlen)   Inj_Rectangle_Length="$2"; shift 2 ;;
        # particle source
        --particlelist) ParticleListFile="$2"; shift 2 ;;
        # geometry manifest
        --manifest)     ManifestFile="$2"; shift 2 ;;
        --seed)         Seed="$2"; shift 2 ;;
        --quiet)        Quiet="$2"; shift 2 ;;
        --noscintillation) NoScintillation="$2"; shift 2 ;;
        --tracelength)  TraceLength="$2"; shift 2 ;;
        --tracepre)     TracePre="$2"; shift 2 ;;
        #
        *)              echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

# Resolve seed: "clock" uses system time, otherwise use the value as-is
if [ "$Seed" = "clock" ]; then
    Seed=$(date +%s)
fi

# For particle list mode, the C++ side handles event/run counts.
# Just ensure we enter batch mode (NumEvents > 0) rather than interactive.
if [ -n "$ParticleListFile" ] && ! $NeventsSet; then
    NumberOfEvents=1
fi

die() { echo "Error: $*" >&2; echo "       (run with --help for usage)" >&2; exit 1; }

# ===== required arguments =====
[ -n "$OutputDirectory" ]                            || die "--outdir is required"
[ -n "$ManifestFile" ]                               || die "--manifest is required"
[ -f "$ManifestFile" ]                               || die "--manifest file not found: $ManifestFile"
[ -z "$ParticleListFile" ] || [ -f "$ParticleListFile" ] \
                                                     || die "--particlelist file not found: $ParticleListFile"
# The process switches live in the GPS macro, which a particle-list run never executes.
[ -z "$ParticleListFile" ] || ! $NoScintillation \
    || die "--noscintillation works only with the GPS source, not with --particlelist"

# Trace times are in ns: a bare number, or a number followed by "ns" (as
# G4ScintKit.jl writes them). Strip the unit and check what remains.
ns_value() {
    local v="${2% ns}"; v="${v%ns}"
    [[ "$v" =~ ^[0-9]*\.?[0-9]+([eE][-+]?[0-9]+)?$ ]] || die "$1 takes a time in ns, got '$2'"
    echo "$v"
}
[ -z "$TraceLength" ] || TraceLength=$(ns_value --tracelength "$TraceLength")
[ -z "$TracePre" ]    || TracePre=$(ns_value --tracepre "$TracePre")

# ===== required env vars =====
: "${BUILDDIR:?BUILDDIR not set — did you source bash_scripts/setup_paths.sh?}"
: "${GODDESS:?GODDESS not set — did you source bash_scripts/setup_paths.sh?}"
[ -x "$BUILDDIR/g4scint" ] || die "g4scint binary not found or not executable: $BUILDDIR/g4scint (did you run bash_scripts/2_compile.sh?)"

GPS_Filename="inj.data"

# ===============================================

mkdir -p "$OutputDirectory"

# Earlier output in this --outdir. A run writes its events to g4sim.h5 only
# when it ends, and the HDF5 writer will not add a second run with the same run
# ID to an existing file, so a partly filled --outdir cannot be topped up: a
# second run there would spend its time and then lose its events. Skip an
# --outdir that already holds the requested events, and refuse one that holds
# fewer. (File names carry --filenamephrase, as RunSimulation.cc builds them.)
GPS_DataFile="$OutputDirectory/Data/inj${FilenamePhrase}.data"
H5_DataFile="$OutputDirectory/Data/g4sim${FilenamePhrase}.h5"
if [ -f "$GPS_DataFile" ]; then
    CompletedEvents=$(grep -c '^EventID:' "$GPS_DataFile" || true)
    if [[ "$CompletedEvents" =~ ^[0-9]+$ ]] && [ "$CompletedEvents" -gt 0 ]; then
        if [ "$CompletedEvents" -ge "$NumberOfEvents" ] && [ -f "$H5_DataFile" ]; then
            echo "Detected $CompletedEvents existing events in $GPS_DataFile,"
            echo "which is >= requested $NumberOfEvents. Nothing to do."
            exit 0
        fi
        die "$OutputDirectory already holds output of an earlier run ($CompletedEvents events in $GPS_DataFile; requested $NumberOfEvents). It cannot be topped up: delete it, or choose another --outdir, to rerun."
    fi
fi

InputDirectory="$OutputDirectory/Input"
rm -rf "$InputDirectory"
mkdir -p "$InputDirectory"

# ------ write GPS macro file -----
GPS_MacFile="$InputDirectory/GPS.mac"
{
    echo "# Macro file for a GeneralParticleSource injection."
    echo "/gps/verbose              0"
    echo "/gps/outFile              $GPS_Filename"
    echo "/gps/particle             $Inj_Particle"
    echo "/gps/energy/eMin          $Inj_Energy"
    echo "/gps/energy/eMax          $Inj_Energy"
    echo "/gps/plane/pos            $Inj_Center"
    echo "/gps/plane/surfaceNormal  $Inj_Direction"
    echo "/gps/plane/shape          rect"
    echo "/gps/plane/posDist        uniform"
    echo "/gps/plane/a              $Inj_Rectangle_Width"
    echo "/gps/plane/b              $Inj_Rectangle_Length"
    echo "/gps/angle/thetaMin       $Inj_ThetaMin"
    echo "/gps/angle/thetaMax       $Inj_ThetaMax"
    echo "/gps/angle/phiMin         $Inj_PhiMin"
    echo "/gps/angle/phiMax         $Inj_PhiMax"
    if $NoScintillation; then
        echo "/process/inactivate Scintillation"
        echo "/process/inactivate Cerenkov"
    fi
    echo
} > "$GPS_MacFile"

# ------ write .init file -----
InitFile="$InputDirectory/Run.init"
: > "$InitFile"

if [[ "$NumberOfEvents" -gt 0 ]]; then
    echo "--batch $NumberOfEvents" >> "$InitFile"
fi
if [ -n "$ParticleListFile" ]; then
    echo "--useParticleList" >> "$InitFile"
    echo "--particleSourceInput $ParticleListFile" >> "$InitFile"
else
    echo "--particleSourceInput $GPS_MacFile" >> "$InitFile"
fi
echo "--outDir      $OutputDirectory" >> "$InitFile"

if ! $TrackOpticalPhotons; then
    echo "speed up: we won't track optical photons!"
    echo "--noOpticalPhotonTracking" >> "$InitFile"
fi
if $WriteSipmPhotons; then
    echo "--writeSipmPhotons" >> "$InitFile"
fi
if $WriteSipmAvalanches; then
    echo "--writeSipmAvalanches" >> "$InitFile"
fi
if [ -n "$FilenamePhrase" ]; then
    echo "--add $FilenamePhrase" >> "$InitFile"
fi
if [ -n "$RunID" ]; then
    echo "--runID $RunID" >> "$InitFile"
fi
echo "--seed $Seed" >> "$InitFile"
echo "will build geometry from manifest: $ManifestFile"
echo "--manifest $ManifestFile" >> "$InitFile"
if $Quiet; then
    echo "--quiet" >> "$InitFile"
fi
if [ -n "$TraceLength" ]; then
    echo "--traceLength $TraceLength" >> "$InitFile"
fi
if [ -n "$TracePre" ]; then
    echo "--tracePreTrigger $TracePre" >> "$InitFile"
fi

# ------ write provenance file -----
# Records what was run, when, where, and against what code. Written before
# launching g4scint so it survives a crash.
InfoFile="$OutputDirectory/run_info.txt"
{
    echo "# run_info.txt — g4scint provenance"
    echo "timestamp:    $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "host:         $(hostname)"
    echo "user:         ${USER:-unknown}"
    echo "cwd:          $(pwd)"
    echo "argv:         ${ALL_ARGS[*]}"
    echo "version:      $(cat "${G4SCINTKIT:-.}/VERSION" 2>/dev/null || echo unknown)"
    echo "BUILDDIR:     $BUILDDIR"
    echo "GODDESS:      $GODDESS"
    echo "binary_mtime: $(stat -f %Sm -t %Y-%m-%dT%H:%M:%S "$BUILDDIR/g4scint" 2>/dev/null \
                         || stat -c %y "$BUILDDIR/g4scint" 2>/dev/null \
                         || echo unknown)"
    if [ -f "$ManifestFile" ]; then
        if command -v shasum >/dev/null 2>&1; then
            echo "manifest_sha: $(shasum -a 256 "$ManifestFile" | awk '{print $1}')"
        elif command -v sha256sum >/dev/null 2>&1; then
            echo "manifest_sha: $(sha256sum "$ManifestFile" | awk '{print $1}')"
        fi
    fi
    # Git provenance: best-effort, never fatal.
    if command -v git >/dev/null 2>&1 && [ -d "${G4SCINTKIT:-}/.git" ]; then
        echo "g4scintkit_sha:  $(git -C "$G4SCINTKIT" rev-parse HEAD 2>/dev/null || echo unknown)"
        echo "g4scintkit_dirty: $(git -C "$G4SCINTKIT" status --porcelain 2>/dev/null | head -c 1 \
                                  | grep -q . && echo yes || echo no)"
        # Submodule SHAs
        git -C "$G4SCINTKIT" submodule status 2>/dev/null \
            | awk '{print "submodule_" $2 ": " $1}'
    fi
} > "$InfoFile"

# ------ dry-run: print artifacts and exit -----
if $DryRun; then
    echo
    echo "=== DRY RUN — not launching g4scint ==="
    echo "--- $InitFile ---"
    cat "$InitFile"
    echo "--- $GPS_MacFile ---"
    cat "$GPS_MacFile"
    echo "--- $InfoFile ---"
    cat "$InfoFile"
    exit 0
fi

# ------ launch g4scint, mirroring stdout/stderr to log.txt -----
LogFile="$OutputDirectory/log.txt"
"$BUILDDIR/g4scint" --init "$InitFile" 2>&1 | tee "$LogFile"
