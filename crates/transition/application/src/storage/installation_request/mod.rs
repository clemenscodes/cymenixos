use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::closure_source::ClosureSource;
use crate::storage::declaration::serial::Serial;
use crate::storage::key_choice::KeyChoice;
use crate::storage::secret_copy::SecretCopy;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InstallationRequest {
    pub generation: String,
    pub key_choice: KeyChoice,
    pub closure_directory: Option<String>,
    pub closure_source: ClosureSource,
    pub declaration_directory: Option<String>,
    pub consents: Vec<Serial>,
    pub secrets: Vec<SecretCopy>,
    pub copies: Vec<SecretCopy>,
}

impl Layer for InstallationRequest {
    type Layer = ApplicationLayer;
}
