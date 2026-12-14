use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::query::Query;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_report::storage_report::StorageReport;

use crate::Error;
use crate::storage::key_choice::KeyChoice;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InspectionRequest {
    pub generation: String,
    pub key_choice: KeyChoice,
    pub consents: Vec<Serial>,
}

impl Layer for InspectionRequest {
    type Layer = ApplicationLayer;
}

impl Query for InspectionRequest {
    type Output = Result<StorageReport, Error>;
}
