use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::consent::Consent;
use crate::finding::Finding;
use crate::growth_mode::GrowthMode;
use crate::layer_state::LayerState;
use crate::migration_admission::MigrationAdmission;
use crate::phase::Phase;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct FindingParts {
    pub parent: LayerState,
    pub phase: Phase,
    pub finding: Finding,
    pub consent: Consent,
    pub growth_mode: GrowthMode,
    pub migration_admission: MigrationAdmission,
}

impl Layer for FindingParts {
    type Layer = DomainLayer;
}

impl ValueObject for FindingParts {}
