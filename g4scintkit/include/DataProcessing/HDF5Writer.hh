/*
 * HDF5Writer.hh
 *
 * Scintillator + SiPM event HDF5 writer.  Accumulates simulation data
 * and writes input, particle_hits, optical_photons, sipm_counts, sipm_photons, sipm_hits,
 * sipm_digi_summary, sipm_trace, and sipm_avalanches tables.
 * Inherits generic I/O utilities from HDF5TableWriter (in GODDeSS).
 */

#ifndef HDF5WRITER_HH_
#define HDF5WRITER_HH_

#include <HDF5TableWriter.hh>
#include <string>
#include <vector>


class HDF5Writer : public HDF5TableWriter
{
public:
	// Version of the output layout, written to every file's root attribute
	// `format_version`. Bump it when a group or column changes in a way readers
	// must know about, and teach G4ScintKit.jl's `load` the new layout
	// (OUTPUT_FORMAT_VERSION there; its test suite checks the two agree).
	// 1: no attribute; sipm_voltage_trace, unlabeled g4sipm rows (until 2026-12).
	// 2: sipm_name on every SiPM table, sipm_trace in photoelectrons.
	static constexpr int kOutputFormatVersion = 2;

	// Record kOutputFormatVersion on the open file, or throw if the file already
	// holds output of another version. Call right after open(), so a run never
	// starts on a file it cannot append to.
	void stampFormatVersion();

	HDF5Writer();
	~HDF5Writer() override;

	// ---- input (1 row per primary particle) ----
	void addInputParticle(
		int event_id,
		const std::string& name,
		int pid,
		double init_pos_x_mm,
		double init_pos_y_mm,
		double init_pos_z_mm,
		double init_kinetic_energy_MeV,
		double init_dir_x,
		double init_dir_y,
		double init_dir_z);

	// ---- particle_hits (1 row per event) ----
	void addParticleHits(
		int event_id,
		double edep_MeV,
		double edep_visible_MeV,
		double edep_primaries_MeV,
		double edep_secondaries_MeV,
		double first_hit_time_ns);

	// ---- optical_photons (1 row per event) ----
	void addOpticalPhotonSummary(
		int event_id,
		int n_cerenkov_primary,
		int n_scinti_primary,
		int n_wls_primary,
		int n_cerenkov_secondary,
		int n_scinti_secondary,
		int n_wls_secondary,
		int n_absorbed_fibre,
		int n_absorbed_sipm,
		int n_absorbed_scinti);

	// ---- sipm_counts (1 row per event and SiPM, long format) ----
	void addSipmCount(
		int event_id,
		const std::string& sipm_name,
		int n_absorbed);

	// ---- sipm_photons (1 row per optical photon absorbed in a GODDeSS SiPM; opt-in) ----
	void addSipmPhoton(
		int event_id,
		const std::string& sipm_name,
		double time_ns,
		double wavelength_nm);

	// When on, sipm_photons is written for every run, even with zero rows
	// (so its presence tells the reader the option was enabled).
	void setWriteSipmPhotons(bool on) { WriteSipmPhotons = on; }

	// ---- sipm_hits (1 row per event and SiPM, GODDeSS or G4SiPM) ----
	void addSipmHitSummary(
		int event_id,
		const std::string& sipm_name,
		int n_hits,
		double first_hit_time_ns,
		double q10_time_ns,
		double q90_time_ns);

	// ---- sipm_digi_summary (1 row per event and SiPM, G4SiPM only) ----
	void addDigiSummary(
		int event_id,
		const std::string& sipm_name,
		int n_photon,
		int n_thermal,
		int n_crosstalk,
		int n_afterpulse);

	// ---- sipm_trace (1 row per event and SiPM, G4SiPM only) ----
	// trace_pe: baseline-subtracted, in photoelectrons (one fully recharged
	// cell's pulse has amplitude 1).
	void addSipmTrace(
		int event_id,
		const std::string& sipm_name,
		double t_min_ns,
		double t_max_ns,
		double time_bin_width_ns,
		const std::vector<double>& trace_pe);

	// ---- sipm_avalanches (1 row per cell avalanche contributing to a trace,
	// G4SiPM only; opt-in) ----
	// weight: the avalanche's charge in units of one fully recharged cell's.
	// cause: G4SipmDigiType (1 photon, 2 thermal, 3 crosstalk, 4 afterpulse).
	void addSipmAvalanche(
		int event_id,
		const std::string& sipm_name,
		double time_ns,
		double weight,
		int cause,
		int cell_id);

	// When on, sipm_avalanches is written for every run, even with zero rows.
	void setWriteSipmAvalanches(bool on) { WriteSipmAvalanches = on; }

protected:
	void writeDatasets() override;
	void clearAll() override;

private:
	// --- input accumulators (1 row per primary) ---
	std::vector<int>         IN_EventId;
	std::vector<std::string> IN_Name;
	std::vector<int>         IN_Pid;
	std::vector<double>      IN_InitPosX;
	std::vector<double>      IN_InitPosY;
	std::vector<double>      IN_InitPosZ;
	std::vector<double>      IN_InitEkin;
	std::vector<double>      IN_InitDirX;
	std::vector<double>      IN_InitDirY;
	std::vector<double>      IN_InitDirZ;

	// --- particle_hits accumulators (1 row per event) ---
	std::vector<int>    PH_EventId;
	std::vector<double> PH_Edep;
	std::vector<double> PH_EdepVis;
	std::vector<double> PH_EdepPri;
	std::vector<double> PH_EdepSec;
	std::vector<double> PH_FirstHitTime;

	// --- optical_photons accumulators ---
	std::vector<int> OP_EventId;
	std::vector<int> OP_NCerPri;
	std::vector<int> OP_NScintiPri;
	std::vector<int> OP_NWlsPri;
	std::vector<int> OP_NCerSec;
	std::vector<int> OP_NScintiSec;
	std::vector<int> OP_NWlsSec;
	std::vector<int> OP_NAbsFibre;
	std::vector<int> OP_NAbsSipm;
	std::vector<int> OP_NAbsScinti;

	// --- sipm_counts accumulators (1 row per event and SiPM) ---
	std::vector<int>         SC_EventId;
	std::vector<std::string> SC_SipmName;
	std::vector<int>         SC_NAbsorbed;

	// --- sipm_photons accumulators (1 row per absorbed photon) ---
	bool                     WriteSipmPhotons = false;
	std::vector<int>         SP_EventId;
	std::vector<std::string> SP_SipmName;
	std::vector<double>      SP_Time;
	std::vector<double>      SP_Wavelength;

	// --- sipm_hits accumulators ---
	std::vector<int>         SH_EventId;
	std::vector<std::string> SH_SipmName;
	std::vector<int>    SH_NHits;
	std::vector<double> SH_FirstTime;
	std::vector<double> SH_Q10Time;
	std::vector<double> SH_Q90Time;

	// --- sipm_digi_summary accumulators ---
	std::vector<int>         DS_EventId;
	std::vector<std::string> DS_SipmName;
	std::vector<int> DS_NPhoton;
	std::vector<int> DS_NThermal;
	std::vector<int> DS_NCrosstalk;
	std::vector<int> DS_NAfterpulse;

	// --- sipm_trace accumulators ---
	std::vector<int>         TR_EventId;
	std::vector<std::string> TR_SipmName;
	std::vector<double>      TR_TMin;
	std::vector<double>      TR_TMax;
	std::vector<double>      TR_TimeBinWidth;
	std::vector<std::vector<double>> TR_Trace;

	// --- sipm_avalanches accumulators (1 row per cell avalanche) ---
	bool                     WriteSipmAvalanches = false;
	std::vector<int>         AV_EventId;
	std::vector<std::string> AV_SipmName;
	std::vector<double>      AV_Time;
	std::vector<double>      AV_Weight;
	std::vector<int>         AV_Cause;
	std::vector<int>         AV_CellId;
};

#endif
