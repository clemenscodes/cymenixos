use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::serial::Serial;

use crate::storage::closure_source::ClosureSource;
use crate::storage::key_choice::KeyChoice;
use crate::storage::secret_placement::SecretPlacement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InstallationRequest {
    pub generation: String,
    pub key_choice: KeyChoice,
    pub closure_directory: Option<String>,
    pub closure_source: ClosureSource,
    pub declaration_directory: Option<String>,
    pub consents: Vec<Serial>,
    pub secrets: Vec<SecretPlacement>,
    pub copies: Vec<SecretPlacement>,
}

impl Layer for InstallationRequest {
    type Layer = ApplicationLayer;
}
