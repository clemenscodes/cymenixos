use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

use crate::storage::confirmation::Confirmation;
use crate::storage::key_choice::KeyChoice;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MigrationRequest {
    pub generation: String,
    pub key_choice: KeyChoice,
    pub confirmation: Confirmation,
}

impl Layer for MigrationRequest {
    type Layer = ApplicationLayer;
}
