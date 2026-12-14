use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_layer::report::Report;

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
