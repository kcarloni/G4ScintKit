#!/usr/bin/env python3
"""Aggregate per-event photon statistics out of g4scint run logs.

Used by 4_baseline.sh to turn a set of runs into one JSON summary that can be
diffed against the same measurement taken under a different Geant4 version.

Only quantities that a Geant4 version change is likely to move are extracted:
photon yields by production process, where the photons are absorbed, and the
primary's energy deposit as a control (it should *not* move, so a change there
points at geometry rather than optical physics).

Both `total` and `mean` are reported. `total` is the more sensitive comparison
when the two runs have the same event count -- it catches a shift too small to
show up against the per-event spread, which is large here (sigma/mean ~ 22%).
"""

import argparse
import json
import re
import statistics as st
import sys
from pathlib import Path

FIELDS = {
    "scintillation":  re.compile(r"^by scintillation:\s+(\d+)"),
    "cerenkov":       re.compile(r"^by Cerenkov radiation:\s+(\d+)"),
    "wls":            re.compile(r"^by WLS:\s+(\d+)"),
    "absorbed_sipm":  re.compile(r"^in SiPM:\s+(\d+)"),
    "absorbed_fibre": re.compile(r"^in fibre:\s+(\d+)"),
    "edep_primary":   re.compile(r"^primaryParticle_E_depos/MeV:\s+([\d.eE+-]+)"),
}


def summarize(path):
    """Return {field: {n, total, mean, stdev}} for one run log."""
    vals = {k: [] for k in FIELDS}
    with open(path, errors="replace") as fh:
        for line in fh:
            s = line.strip()
            for key, rx in FIELDS.items():
                m = rx.match(s)
                if m:
                    vals[key].append(float(m.group(1)))

    out = {}
    for key, v in vals.items():
        if not v:
            continue
        out[key] = {
            "n": len(v),
            "total": round(sum(v), 4),
            "mean": round(st.mean(v), 4),
            "stdev": round(st.stdev(v), 4) if len(v) > 1 else 0.0,
        }
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("logs", nargs="+", help="g4scint run logs")
    ap.add_argument("--geant4", default="unknown", help="Geant4 version tag")
    args = ap.parse_args()

    runs = {}
    for p in args.logs:
        name = Path(p).stem
        s = summarize(p)
        if not s:
            print(f"warning: no event data parsed from {p}", file=sys.stderr)
        runs[name] = s

    print(json.dumps({"geant4": args.geant4, "runs": runs}, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
