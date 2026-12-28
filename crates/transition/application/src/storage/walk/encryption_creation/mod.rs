use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum EncryptionCreation {
    #[default]
    Absence,
    Presence,
}

impl Layer for EncryptionCreation {
    type Layer = ApplicationLayer;
}
