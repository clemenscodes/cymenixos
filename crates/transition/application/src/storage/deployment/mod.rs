pub mod parts;

use domain_driven_design_core::application_service::ApplicationService;
use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::query::SynchronousQueryHandler;
use transition_core_generation::cost::Cost;
use transition_core_storage_plan::plan_verdict::PlanVerdict;

use crate::Error;
use crate::storage::composition::StorageComposition;
use crate::storage::declaration_presence::DeclarationPresence;
use crate::storage::inspection_request::InspectionRequest;
use crate::storage::key_choice::KeyChoice;
use crate::storage::storage_service::StorageService;
use crate::transition::Transition;
use parts::DeploymentParts;

pub struct Deployment<C: StorageComposition> {
    transition: Transition<C>,
    storage: StorageService<C>,
}

impl<C: StorageComposition> Layer for Deployment<C> {
    type Layer = ApplicationLayer;
}

impl<C: StorageComposition> ApplicationService for Deployment<C> {}

impl<C: StorageComposition> From<DeploymentParts<C>> for Deployment<C> {
    fn from(parts: DeploymentParts<C>) -> Self {
        let DeploymentParts {
            transition,
            storage,
        } = parts;
        Self {
            transition,
            storage,
        }
    }
}

impl<C: StorageComposition> Deployment<C> {
    pub fn try_boot(&self, generation: &str) -> Result<(), Error> {
        let cost = self.transition.try_read_change_cost(generation)?;
        if cost >= Cost::Migration {
            self.try_confirm_storage(generation)?;
        }
        self.transition.try_boot(generation)
    }

    fn try_confirm_storage(&self, generation: &str) -> Result<(), Error> {
        let presence = self.storage.try_read_declaration_presence(generation)?;
        if presence == DeclarationPresence::Absence {
            return Ok(());
        }
        let request = InspectionRequest {
            generation: generation.to_owned(),
            key_choice: KeyChoice::default(),
            consents: Vec::new(),
        };
        let plan = self.storage.resolve_query(request)?;
        match plan.verdict() {
            PlanVerdict::Agreement => Ok(()),
            PlanVerdict::Migration => Err(Error::StorageMigrationPending),
            PlanVerdict::Change | PlanVerdict::Lock => Err(Error::StorageDifference),
            PlanVerdict::Contradiction => {
                let serials = plan
                    .contradicting_serials()
                    .iter()
                    .map(ToString::to_string)
                    .collect();
                Err(Error::StorageContradiction { serials })
            }
        }
    }
}
