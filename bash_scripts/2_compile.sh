#!/bin/bash

PATHS="$(dirname "${BASH_SOURCE[0]}")/setup_paths.sh"
[[ -f "$PATHS" ]] || PATHS="${PATHS}.example"
source "$PATHS"

cd "$BUILDROOT" || {
    echo "2_compile: $BUILDROOT does not exist -- run 1_setup.sh first." >&2
    exit 1; }
make g4scint