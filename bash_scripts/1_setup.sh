#!/bin/bash

# Source the user's local setup_paths.sh if present, otherwise the
# committed .example (which derives all paths from this script's location
# and reads GEANT4_INSTALL_DIR from the environment).
#
# setup_paths.sh `return 1`s on a bad or missing GEANT4_INSTALL_DIR. Bail here
# rather than carrying on with G4SCINTKIT/G4SIPM unset: cmake would then be
# handed an empty source directory and report a confusing failure several
# steps away from the actual cause.
PATHS="$(dirname "${BASH_SOURCE[0]}")/setup_paths.sh"
[[ -f "$PATHS" ]] || PATHS="${PATHS}.example"
source "$PATHS" || { echo "1_setup: environment setup failed; see above." >&2; exit 1; }

# Build g4sipm first if not already built. Accept any of the three possible
# library names: .dylib on macOS, .so on Linux, and .a when Geant4 itself is
# static (g4sipm follows Geant4_shared_FOUND, so a static Geant4 yields a
# static libg4sipm -- checking only for the shared name would rebuild it on
# every run).
# The library is looked for in the version-scoped build dir, so a libg4sipm
# built against a different Geant4 no longer counts as "already built" -- the
# old check looked in a single shared path and happily reused a stale library.
_have_g4sipm=
for _ext in dylib so a; do
    [ -f "$G4SIPM_BUILDDIR/g4sipm/libg4sipm.$_ext" ] && _have_g4sipm=1
done
if [ -z "$_have_g4sipm" ]; then
    # A failed g4sipm build is fatal: configuring the main project anyway just
    # reports the library as missing later, burying the real error.
    "$G4SIPM/1_setup.sh" || {
        echo "1_setup: g4sipm build failed; see the g4sipm output above." >&2
        echo "  The main project cannot be configured without it." >&2
        exit 1
    }
fi
unset _have_g4sipm _ext

mkdir -p "$BUILDROOT" && cd "$BUILDROOT" || {
    echo "1_setup: could not create or enter $BUILDROOT" >&2; exit 1; }
if [ -f CMakeCache.txt ]; then rm CMakeCache.txt; fi

# Geant4 / Boost are discovered by find_package via standard CMake search.
# Hint with -DGeant4_DIR=... or -DBOOST_ROOT=... here if your install lives
# somewhere CMake won't find on its own.
cmake \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DG4SIPM_DIR="$G4SIPM" \
    -DG4SIPM_LIB_DIR="$G4SIPM_BUILDDIR/g4sipm" \
    "$G4SCINTKIT"

echo "1_setup: configured against Geant4 $G4TAG in $BUILDROOT"
