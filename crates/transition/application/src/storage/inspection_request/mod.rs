use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::query::Query;

use crate::Error;
use crate::storage::declaration::serial::Serial;
use crate::storage::key_choice::KeyChoice;
use crate::storage::report::storage_report::StorageReport;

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
