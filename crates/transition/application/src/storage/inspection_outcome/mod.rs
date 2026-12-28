use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::report::storage_report::StorageReport;
use crate::storage::walk::encryption_creation::EncryptionCreation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InspectionOutcome {
    pub storage_report: StorageReport,
    pub encryption_creation: EncryptionCreation,
}

impl Layer for InspectionOutcome {
    type Layer = ApplicationLayer;
}
