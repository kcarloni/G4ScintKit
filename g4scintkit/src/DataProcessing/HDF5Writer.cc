/*
 * HDF5Writer.cc
 *
 * Scintillator + SiPM event HDF5 writer implementation.
 */

#include <HDF5Writer.hh>

#include <stdexcept>


HDF5Writer::HDF5Writer()
{
}

HDF5Writer::~HDF5Writer()
{
}

void HDF5Writer::clearAll()
{
	IN_EventId.clear();
	IN_Name.clear();
	IN_Pid.clear();
	IN_InitPosX.clear();
	IN_InitPosY.clear();
	IN_InitPosZ.clear();
	IN_InitEkin.clear();
	IN_InitDirX.clear();
	IN_InitDirY.clear();
	IN_InitDirZ.clear();

	PH_EventId.clear();
	PH_Edep.clear();
	PH_EdepVis.clear();
	PH_EdepPri.clear();
	PH_EdepSec.clear();
	PH_FirstHitTime.clear();

	OP_EventId.clear();
	OP_NCerPri.clear();
	OP_NScintiPri.clear();
	OP_NWlsPri.clear();
	OP_NCerSec.clear();
	OP_NScintiSec.clear();
	OP_NWlsSec.clear();
	OP_NAbsFibre.clear();
	OP_NAbsSipm.clear();
	OP_NAbsScinti.clear();

	SC_EventId.clear();
	SC_SipmName.clear();
	SC_NAbsorbed.clear();

	SP_EventId.clear();
	SP_SipmName.clear();
	SP_Time.clear();
	SP_Wavelength.clear();

	SH_EventId.clear();
	SH_SipmName.clear();
	SH_NHits.clear();
	SH_FirstTime.clear();
	SH_Q10Time.clear();
	SH_Q90Time.clear();

	DS_EventId.clear();
	DS_SipmName.clear();
	DS_NPhoton.clear();
	DS_NThermal.clear();
	DS_NCrosstalk.clear();
	DS_NAfterpulse.clear();

	TR_EventId.clear();
	TR_SipmName.clear();
	TR_TMin.clear();
	TR_TMax.clear();
	TR_TimeBinWidth.clear();
	TR_Trace.clear();

	AV_EventId.clear();
	AV_SipmName.clear();
	AV_Time.clear();
	AV_Weight.clear();
	AV_Cause.clear();
	AV_CellId.clear();
}

// ---------- per-event accumulation ----------

void HDF5Writer::addInputParticle(
	int event_id,
	const std::string& name,
	int pid,
	double init_pos_x_mm,
	double init_pos_y_mm,
	double init_pos_z_mm,
	double init_kinetic_energy_MeV,
	double init_dir_x,
	double init_dir_y,
	double init_dir_z)
{
	IN_EventId.push_back(event_id);
	IN_Name.push_back(name);
	IN_Pid.push_back(pid);
	IN_InitPosX.push_back(init_pos_x_mm);
	IN_InitPosY.push_back(init_pos_y_mm);
	IN_InitPosZ.push_back(init_pos_z_mm);
	IN_InitEkin.push_back(init_kinetic_energy_MeV);
	IN_InitDirX.push_back(init_dir_x);
	IN_InitDirY.push_back(init_dir_y);
	IN_InitDirZ.push_back(init_dir_z);
}

void HDF5Writer::addParticleHits(
	int event_id,
	double edep_MeV,
	double edep_visible_MeV,
	double edep_primaries_MeV,
	double edep_secondaries_MeV,
	double first_hit_time_ns)
{
	PH_EventId.push_back(event_id);
	PH_Edep.push_back(edep_MeV);
	PH_EdepVis.push_back(edep_visible_MeV);
	PH_EdepPri.push_back(edep_primaries_MeV);
	PH_EdepSec.push_back(edep_secondaries_MeV);
	PH_FirstHitTime.push_back(first_hit_time_ns);
}

void HDF5Writer::addOpticalPhotonSummary(
	int event_id,
	int n_cerenkov_primary,
	int n_scinti_primary,
	int n_wls_primary,
	int n_cerenkov_secondary,
	int n_scinti_secondary,
	int n_wls_secondary,
	int n_absorbed_fibre,
	int n_absorbed_sipm,
	int n_absorbed_scinti)
{
	OP_EventId.push_back(event_id);
	OP_NCerPri.push_back(n_cerenkov_primary);
	OP_NScintiPri.push_back(n_scinti_primary);
	OP_NWlsPri.push_back(n_wls_primary);
	OP_NCerSec.push_back(n_cerenkov_secondary);
	OP_NScintiSec.push_back(n_scinti_secondary);
	OP_NWlsSec.push_back(n_wls_secondary);
	OP_NAbsFibre.push_back(n_absorbed_fibre);
	OP_NAbsSipm.push_back(n_absorbed_sipm);
	OP_NAbsScinti.push_back(n_absorbed_scinti);
}

void HDF5Writer::addSipmCount(
	int event_id,
	const std::string& sipm_name,
	int n_absorbed)
{
	SC_EventId.push_back(event_id);
	SC_SipmName.push_back(sipm_name);
	SC_NAbsorbed.push_back(n_absorbed);
}

void HDF5Writer::addSipmPhoton(
	int event_id,
	const std::string& sipm_name,
	double time_ns,
	double wavelength_nm)
{
	SP_EventId.push_back(event_id);
	SP_SipmName.push_back(sipm_name);
	SP_Time.push_back(time_ns);
	SP_Wavelength.push_back(wavelength_nm);
}

void HDF5Writer::addSipmHitSummary(
	int event_id,
	const std::string& sipm_name,
	int n_hits,
	double first_hit_time_ns,
	double q10_time_ns,
	double q90_time_ns)
{
	SH_EventId.push_back(event_id);
	SH_SipmName.push_back(sipm_name);
	SH_NHits.push_back(n_hits);
	SH_FirstTime.push_back(first_hit_time_ns);
	SH_Q10Time.push_back(q10_time_ns);
	SH_Q90Time.push_back(q90_time_ns);
}

void HDF5Writer::addDigiSummary(
	int event_id,
	const std::string& sipm_name,
	int n_photon,
	int n_thermal,
	int n_crosstalk,
	int n_afterpulse)
{
	DS_EventId.push_back(event_id);
	DS_SipmName.push_back(sipm_name);
	DS_NPhoton.push_back(n_photon);
	DS_NThermal.push_back(n_thermal);
	DS_NCrosstalk.push_back(n_crosstalk);
	DS_NAfterpulse.push_back(n_afterpulse);
}

void HDF5Writer::addSipmTrace(
	int event_id,
	const std::string& sipm_name,
	double t_min_ns,
	double t_max_ns,
	double time_bin_width_ns,
	const std::vector<double>& trace_pe)
{
	TR_EventId.push_back(event_id);
	TR_SipmName.push_back(sipm_name);
	TR_TMin.push_back(t_min_ns);
	TR_TMax.push_back(t_max_ns);
	TR_TimeBinWidth.push_back(time_bin_width_ns);
	TR_Trace.push_back(trace_pe);
}

void HDF5Writer::addSipmAvalanche(
	int event_id,
	const std::string& sipm_name,
	double time_ns,
	double weight,
	int cause,
	int cell_id)
{
	AV_EventId.push_back(event_id);
	AV_SipmName.push_back(sipm_name);
	AV_Time.push_back(time_ns);
	AV_Weight.push_back(weight);
	AV_Cause.push_back(cause);
	AV_CellId.push_back(cell_id);
}

// ---------- HDF5 writing ----------

// Record the output format version on the file, once. A file that is appended
// to (resumed runs) must already carry the same version, so one file never
// mixes layouts.
void HDF5Writer::stampFormatVersion()
{
	const char* key = "format_version";
	if (File->attrExists(key)) {
		int existing = 0;
		File->openAttribute(key).read(H5::PredType::NATIVE_INT, &existing);
		if (existing != kOutputFormatVersion)
			throw std::runtime_error("HDF5Writer: " + Filename + " has output format version "
			    + std::to_string(existing) + ", this g4scint writes version "
			    + std::to_string(kOutputFormatVersion) + "; write to a new output directory");
		return;
	}
	if (File->getNumObjs() > 0)
		throw std::runtime_error("HDF5Writer: " + Filename + " holds output from a g4scint "
		    "older than output format version 2; write to a new output directory");
	H5::DataSpace scalar(H5S_SCALAR);
	H5::Attribute attr = File->createAttribute(key, H5::PredType::NATIVE_INT, scalar);
	attr.write(H5::PredType::NATIVE_INT, &kOutputFormatVersion);
}

void HDF5Writer::writeDatasets()
{
	// Skip if no data was accumulated (e.g. from a zero-event init run)
	if (IN_EventId.empty() && PH_EventId.empty() && OP_EventId.empty()
	    && SC_EventId.empty() && SP_EventId.empty()
	    && SH_EventId.empty() && DS_EventId.empty() && TR_EventId.empty()
	    && AV_EventId.empty())
		return;

	std::string runGroupName = "g4run_" + std::to_string(RunId);
	H5::Group runGrp = createOrderedGroup(*File, runGroupName);

	// --- input (1 row per primary particle) ---
	if (!IN_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "input");
		writeIntDataset(grp, "g4event_id", IN_EventId);
		writeStringDataset(grp, "name", IN_Name);
		writeIntDataset(grp, "pid", IN_Pid);
		writeDoubleDataset(grp, "init_pos_x_mm", IN_InitPosX);
		writeDoubleDataset(grp, "init_pos_y_mm", IN_InitPosY);
		writeDoubleDataset(grp, "init_pos_z_mm", IN_InitPosZ);
		writeDoubleDataset(grp, "init_kinetic_energy_MeV", IN_InitEkin);
		writeDoubleDataset(grp, "init_dir_x", IN_InitDirX);
		writeDoubleDataset(grp, "init_dir_y", IN_InitDirY);
		writeDoubleDataset(grp, "init_dir_z", IN_InitDirZ);
	}

	// --- particle_hits (1 row per event) ---
	if (!PH_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "particle_hits");
		writeIntDataset(grp, "g4event_id", PH_EventId);
		writeDoubleDataset(grp, "edep_MeV", PH_Edep);
		writeDoubleDataset(grp, "edep_visible_MeV", PH_EdepVis);
		writeDoubleDataset(grp, "edep_primaries_MeV", PH_EdepPri);
		writeDoubleDataset(grp, "edep_secondaries_MeV", PH_EdepSec);
		writeDoubleDataset(grp, "first_hit_time_ns", PH_FirstHitTime);
	}

	// --- optical_photons ---
	if (!OP_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "optical_photons");
		writeIntDataset(grp, "g4event_id", OP_EventId);
		writeIntDataset(grp, "n_cerenkov_primary", OP_NCerPri);
		writeIntDataset(grp, "n_scinti_primary", OP_NScintiPri);
		writeIntDataset(grp, "n_wls_primary", OP_NWlsPri);
		writeIntDataset(grp, "n_cerenkov_secondary", OP_NCerSec);
		writeIntDataset(grp, "n_scinti_secondary", OP_NScintiSec);
		writeIntDataset(grp, "n_wls_secondary", OP_NWlsSec);
		writeIntDataset(grp, "n_absorbed_fibre", OP_NAbsFibre);
		writeIntDataset(grp, "n_absorbed_sipm", OP_NAbsSipm);
		writeIntDataset(grp, "n_absorbed_scinti", OP_NAbsScinti);
	}

	// --- sipm_hits (1 row per event and SiPM) ---
	if (!SH_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_hits");
		writeIntDataset(grp, "g4event_id", SH_EventId);
		writeStringDataset(grp, "sipm_name", SH_SipmName);
		writeIntDataset(grp, "n_hits", SH_NHits);
		writeDoubleDataset(grp, "first_hit_time_ns", SH_FirstTime);
		writeDoubleDataset(grp, "q10_time_ns", SH_Q10Time);
		writeDoubleDataset(grp, "q90_time_ns", SH_Q90Time);
	}

	// --- sipm_digi_summary (1 row per event and G4SiPM SiPM) ---
	if (!DS_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_digi_summary");
		writeIntDataset(grp, "g4event_id", DS_EventId);
		writeStringDataset(grp, "sipm_name", DS_SipmName);
		writeIntDataset(grp, "n_photon", DS_NPhoton);
		writeIntDataset(grp, "n_thermal", DS_NThermal);
		writeIntDataset(grp, "n_crosstalk", DS_NCrosstalk);
		writeIntDataset(grp, "n_afterpulse", DS_NAfterpulse);
	}

	// --- sipm_trace (1 row per event and G4SiPM SiPM; trace in photoelectrons) ---
	if (!TR_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_trace");
		writeIntDataset(grp, "g4event_id", TR_EventId);
		writeStringDataset(grp, "sipm_name", TR_SipmName);
		writeDoubleDataset(grp, "t_min_ns", TR_TMin);
		writeDoubleDataset(grp, "t_max_ns", TR_TMax);
		writeDoubleDataset(grp, "time_bin_width_ns", TR_TimeBinWidth);
		write2DDoubleDataset(grp, "trace", TR_Trace);
	}

	// --- sipm_counts (1 row per event and SiPM, long format) ---
	// Written last so the creation order of the pre-existing groups is unchanged.
	if (!SC_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_counts");
		writeIntDataset(grp, "g4event_id", SC_EventId);
		writeStringDataset(grp, "sipm_name", SC_SipmName);
		writeIntDataset(grp, "n_absorbed", SC_NAbsorbed);
	}

	// --- sipm_photons (1 row per absorbed photon; only with --writeSipmPhotons) ---
	// Written after sipm_counts so existing groups keep their creation order.
	// With the option on, the group is written even with zero rows (e.g. no
	// optical photon tracking, or only G4SiPM-model SiPMs): the base-class
	// helpers skip empty vectors, so zero-length datasets are created here.
	if (WriteSipmPhotons || !SP_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_photons");
		if (SP_EventId.empty()) {
			hsize_t dims[1] = { 0 };
			H5::DataSpace empty(1, dims);
			H5::StrType strType(H5::PredType::C_S1, H5T_VARIABLE);
			grp.createDataSet("g4event_id", H5::PredType::NATIVE_INT, empty);
			grp.createDataSet("sipm_name", strType, empty);
			grp.createDataSet("time_ns", H5::PredType::NATIVE_DOUBLE, empty);
			grp.createDataSet("wavelength_nm", H5::PredType::NATIVE_DOUBLE, empty);
		} else {
			writeIntDataset(grp, "g4event_id", SP_EventId);
			writeStringDataset(grp, "sipm_name", SP_SipmName);
			writeDoubleDataset(grp, "time_ns", SP_Time);
			writeDoubleDataset(grp, "wavelength_nm", SP_Wavelength);
		}
	}

	// --- sipm_avalanches (1 row per cell avalanche; only with --writeSipmAvalanches) ---
	// Written last, and with zero rows when the option is on, as sipm_photons is.
	if (WriteSipmAvalanches || !AV_EventId.empty()) {
		H5::Group grp = createOrderedGroup(runGrp, "sipm_avalanches");
		if (AV_EventId.empty()) {
			hsize_t dims[1] = { 0 };
			H5::DataSpace empty(1, dims);
			H5::StrType strType(H5::PredType::C_S1, H5T_VARIABLE);
			grp.createDataSet("g4event_id", H5::PredType::NATIVE_INT, empty);
			grp.createDataSet("sipm_name", strType, empty);
			grp.createDataSet("time_ns", H5::PredType::NATIVE_DOUBLE, empty);
			grp.createDataSet("weight", H5::PredType::NATIVE_DOUBLE, empty);
			grp.createDataSet("cause", H5::PredType::NATIVE_INT, empty);
			grp.createDataSet("cell_id", H5::PredType::NATIVE_INT, empty);
		} else {
			writeIntDataset(grp, "g4event_id", AV_EventId);
			writeStringDataset(grp, "sipm_name", AV_SipmName);
			writeDoubleDataset(grp, "time_ns", AV_Time);
			writeDoubleDataset(grp, "weight", AV_Weight);
			writeIntDataset(grp, "cause", AV_Cause);
			writeIntDataset(grp, "cell_id", AV_CellId);
		}
	}

}
