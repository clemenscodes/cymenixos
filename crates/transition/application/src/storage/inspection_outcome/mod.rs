use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_plan::storage_plan::StoragePlan;

use crate::storage::walk::encryption_creation::EncryptionCreation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InspectionOutcome {
    pub plan: StoragePlan,
    pub encryption_creation: EncryptionCreation,
}

impl Layer for InspectionOutcome {
    type Layer = ApplicationLayer;
}
