use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct KeyChoice {
    pub key_file: Option<String>,
    pub passphrase_file: Option<String>,
}

impl Layer for KeyChoice {
    type Layer = ApplicationLayer;
}
