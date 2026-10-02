# Regenerate the example manifests in this directory from the designs bundled
# with G4ScintKit.jl (examples/designs/; see the README there).
#
# Run it against any environment that has G4ScintKit available, e.g.
#
#   julia --project=G4ScintKit.jl g4scintkit/examples/generate_examples.jl
#
# (instantiate that environment first: julia --project=G4ScintKit.jl -e
# 'using Pkg; Pkg.instantiate()').
#
# The committed .manifest files are this script's output. They carry
# GODDESS-relative material paths, so they are portable across machines and can
# be run directly by the C++ binary on any checkout that has sourced
# bash_scripts/setup_paths.sh.

using AstroParticleUnits
using G4ScintKit

const DESIGNS = normpath(joinpath(@__DIR__, "..", "..", "G4ScintKit.jl", "examples", "designs"))
include(joinpath(DESIGNS, "11_block.jl"))
include(joinpath(DESIGNS, "12_ring.jl"))
include(joinpath(DESIGNS, "21_single_bar.jl"))
include(joinpath(DESIGNS, "22_multi_bar.jl"))

# single_bar/multi_bar read out with the GODDeSS generic photon detector, an
# idealised tile. sipm_model reads the same single-bar geometry out with a real g4sipm
# model instead -- the die size then comes from the model rather than from the
# fibre bundle, and the SIPM line gains a `model=` field. ring_4sipm and
# block_short_end have no fibres: their SiPMs read the scintillator directly.
for (spec, file) in ((SingleBarSpec(), "single_bar.manifest"),
                     (MultiBarSpec(), "multi_bar.manifest"),
                     (SingleBarSpec(sipm_model = "hamamatsu-s12573-100c"),
                      "single_bar_g4sipm.manifest"),
                     (RingSpec(n_sipm = 4), "ring_4sipm.manifest"),
                     (BlockSpec(sipm_end = :short), "block_short_end.manifest"))
    manifest = build_manifest(spec)
    out = write_manifest(joinpath(@__DIR__, file), manifest)
    println("wrote ", basename(out), "  (",
            length(scintillators(manifest)), " scint, ",
            length(fibers(manifest)), " fiber, ",
            length(wraps(manifest)), " wrap, ",
            length(sipms(manifest)), " sipm)")
end
