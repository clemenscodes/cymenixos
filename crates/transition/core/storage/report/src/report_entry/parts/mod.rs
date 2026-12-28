use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_layer::report::Report;

use crate::serial::Serial;
use crate::subject::Subject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReportEntryParts {
    pub subject: Subject,
    pub serial: Serial,
    pub report: Report,
}

impl Layer for ReportEntryParts {
    type Layer = DomainLayer;
}

impl ValueObject for ReportEntryParts {}
