#!/bin/bash
#
# Run a fixed set of reference geometries and record comparable photon
# statistics, so the same measurement can be repeated against a different
# Geant4 version (or after a physics-affecting change to GODDeSS) and the two
# compared directly.
#
# Everything that affects the numbers is pinned here -- geometry, event count,
# seed, and injection position -- because a baseline is only meaningful if the
# comparison run uses identical settings. In particular multi_bar.manifest has
# a 1mm gap on the x=0 axis, so the beam is offset onto the centre of bar 3;
# injecting at the default x=0 passes straight through and records nothing.
#
#   4_baseline.sh                 write to output/baseline_g4-<version>/
#   4_baseline.sh --outdir DIR    write somewhere else
#   4_baseline.sh --quick         10x fewer events, for a smoke test
#   4_baseline.sh --scale N       N times more events, for a tighter bound
#
# On statistics: the per-event spread on SiPM photons is ~23%, so the default
# 200 events resolve a shift in the mean to ~1.6%, and comparing two runs to
# ~2.3%. Scaling up by N tightens that as sqrt(N) -- --scale 5 reaches ~1%.
#
# Writes <outdir>/summary.json, which is what you actually diff between
# versions; the per-run logs and HDF5 output are kept alongside it.

set -u

PATHS="$(dirname "${BASH_SOURCE[0]}")/setup_paths.sh"
[[ -f "$PATHS" ]] || PATHS="${PATHS}.example"
source "$PATHS" || { echo "4_baseline: environment setup failed; see above." >&2; exit 1; }

OUTDIR="$G4SCINTKIT/output/baseline_g4-$G4TAG"
SCALE=1
while [[ $# -gt 0 ]]; do
    case "$1" in
        --outdir) OUTDIR="$2"; shift 2 ;;
        --outdir=*) OUTDIR="${1#*=}"; shift ;;
        --quick)  SCALE=10; shift ;;
        --scale)  SCALE="$(python3 -c "print(1.0/float('$2'))")"; shift 2 ;;
        --scale=*) SCALE="$(python3 -c "print(1.0/float('${1#*=}'))")"; shift ;;
        -h|--help) sed -n '2,22p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "4_baseline: unknown option '$1'" >&2; exit 1 ;;
    esac
done

[[ -x "$BUILDDIR/g4scint" ]] || {
    echo "4_baseline: no g4scint at $BUILDDIR -- run 1_setup.sh and 2_compile.sh first." >&2
    exit 1; }

mkdir -p "$OUTDIR" || exit 1

{
    echo "date:          $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "geant4:        $G4TAG"
    echo "geant4_prefix: $GEANT4_INSTALL_DIR"
    # Flag a dirty tree explicitly. A commit hash alone is actively misleading
    # here: the numbers come from the built binary, which may contain
    # uncommitted work that the hash does not describe.
    if git -C "$G4SCINTKIT" diff --quiet HEAD 2>/dev/null; then
        echo "parent_HEAD:   $(git -C "$G4SCINTKIT" rev-parse HEAD 2>/dev/null)"
    else
        echo "parent_HEAD:   $(git -C "$G4SCINTKIT" rev-parse HEAD 2>/dev/null)  *** WORKING TREE DIRTY ***"
    fi
    echo "binary_mtime:  $(date -u -r "$BUILDDIR/g4scint" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)"
    echo "submodules:"
    git -C "$G4SCINTKIT" submodule status 2>/dev/null | sed 's/^/  /'
    echo "compiler:      $(c++ --version 2>/dev/null | head -1)"
} > "$OUTDIR/provenance.txt"

# name | manifest | events | trackphotons | injection position
#
# The photon-tracking runs are the physics baseline. The no-tracking runs are
# ~70x faster and check geometry and energy deposition independently, which
# localises a discrepancy: if only the tracking runs move, the change is in
# optical transport rather than in the geometry or the primary interaction.
RUNS=(
    "single_bar_photons|single_bar.manifest|200|true|0 200 0 mm"
    "multi_bar_photons|multi_bar.manifest|100|true|25.25 200 0 mm"
    "single_bar_fast|single_bar.manifest|500|false|0 200 0 mm"
    "multi_bar_fast|multi_bar.manifest|500|false|25.25 200 0 mm"
)

_status=0
for _spec in "${RUNS[@]}"; do
    IFS='|' read -r _name _manifest _nev _track _pos <<< "$_spec"
    _nev="$(python3 -c "print(max(1, round($_nev / $SCALE)))")"
    echo "=== $_name: $_nev events, trackphotons=$_track, injpos='$_pos'"
    rm -rf "${OUTDIR:?}/$_name"
    bash "$SIMDIR/run.sh" \
        --outdir       "$OUTDIR/$_name" \
        --manifest     "$G4SCINTKIT/g4scintkit/examples/$_manifest" \
        --nevents      "$_nev" \
        --trackphotons "$_track" \
        --injpos       "$_pos" \
        --seed         12345 \
        > "$OUTDIR/$_name.log" 2>&1
    _rc=$?
    echo "    exit=$_rc"
    [[ $_rc -eq 0 ]] || _status=1
done

python3 "$(dirname "${BASH_SOURCE[0]}")/baseline_summary.py" \
        --geant4 "$G4TAG" "$OUTDIR"/*.log > "$OUTDIR/summary.json" || _status=1

echo
echo "baseline written to $OUTDIR/summary.json"
exit $_status
