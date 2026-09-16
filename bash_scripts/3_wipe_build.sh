#!/bin/bash
#
# Wipe generated build directories so the next 1_setup.sh reconfigures from
# scratch.
#
# Build trees are version-scoped (build/g4-<version>/ and
# g4sipm/build/g4-<version>/), so switching Geant4 versions no longer requires
# a wipe -- each version keeps its own tree. This script is for the other
# cases: a genuinely corrupt cache, or reclaiming space.
#
#   3_wipe_build.sh            wipe every version's trees
#   3_wipe_build.sh 10.6.0     wipe only the trees for that Geant4 version
#   3_wipe_build.sh --list     show what exists without deleting anything
#
# Paths are derived from this script's location and no environment setup is
# needed -- deliberately, since a broken Geant4 install is one of the reasons
# you might be wiping, and sourcing setup_paths.sh would fail in that case.

G4SCINTKIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

_roots=("$G4SCINTKIT/build" "$G4SCINTKIT/g4sipm/build")

case "${1:-}" in
    --list)
        _any=
        for _r in "${_roots[@]}"; do
            for _d in "$_r"/g4-*; do
                [ -d "$_d" ] && { _any=1; echo "$(du -sh "$_d" 2>/dev/null | cut -f1)	$_d"; }
            done
        done
        for _legacy in "$G4SCINTKIT/build/g4scintkit" "$G4SCINTKIT/g4sipm/build/g4sipm"; do
            [ -d "$_legacy" ] && { _any=1
                echo "$(du -sh "$_legacy" 2>/dev/null | cut -f1)	$_legacy  (pre-version-scoping layout)"; }
        done
        [ -n "$_any" ] || echo "no build trees found"
        exit 0
        ;;
    "")   _pattern="g4-*" ;;
    *)    _pattern="g4-$1" ;;
esac

_found=
for _r in "${_roots[@]}"; do
    for _d in "$_r"/$_pattern; do
        if [ -d "$_d" ]; then
            _found=1
            echo "wiping  $_d"
            rm -rf "$_d"
        fi
    done
done

# Pre-toggle layouts put the trees directly at build/ and g4sipm/build/ with no
# version subdirectory. Clear those too so an older checkout does not leave a
# stale unscoped tree behind that nothing will ever rebuild or notice.
for _legacy in "$G4SCINTKIT/build/g4scintkit" "$G4SCINTKIT/g4sipm/build/g4sipm"; do
    if [ -d "$_legacy" ]; then
        _found=1
        echo "wiping  $_legacy  (pre-version-scoping layout)"
        rm -rf "$_legacy"
    fi
done

[ -n "$_found" ] || echo "nothing to wipe (no build trees found)"
