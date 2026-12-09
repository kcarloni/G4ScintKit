/*
 * author:      Erik Dietz-Laursonn
 * institution: Physics Institute 3A, RWTH Aachen University, Aachen, Germany
 * copyright:   Creative Commons Attribution-NonCommercial-ShareAlike 3.0 Unported License
 */


#include <G4EmSaturation.hh>
#include <G4Event.hh>
#include <G4EventManager.hh>
#include <G4LossTableManager.hh>
#include <G4RunManager.hh>

#include <ScintillatorSensitiveDetector.hh>
#include <SteppingAction.hh>
#include <UserEventInformation.hh>



// class variables begin with capital letters, local variables with small letters



/**
 *  Function that will be called by Geant4 for each step.
 */
void SteppingAction::UserSteppingAction(const G4Step* theStep)
{
	G4Track* theTrack = theStep->GetTrack();

	// if the particle is no optical photon, add up its Birks-quenched ("visible") energy deposit in the
	// scintillators, over the same steps whose raw deposit the scintillator's sensitive detector adds up, and stop here
	if(theTrack->GetDefinition() != G4OpticalPhoton::OpticalPhotonDefinition())
	{
		if(dynamic_cast<ScintillatorSensitiveDetector*>(theStep->GetPreStepPoint()->GetSensitiveDetector()))
		{
			UserEventInformation* eventInformation = (UserEventInformation*)G4EventManager::GetEventManager()->GetUserInformation();
			eventInformation->AddVisibleEnergyDeposit(G4LossTableManager::Instance()->EmSaturation()->VisibleEnergyDepositionAtAStep(theStep));
		}
		return;
	}

	G4bool trackOpticalPhotons = Messenger->GetTrackPhotons();
	if(!trackOpticalPhotons) theTrack->SetTrackStatus(fStopAndKill);

	Messenger->GetGoddessMessenger()->GetDataStorage()->SavePreviousStepOpticalPhotonData(theStep);
}
