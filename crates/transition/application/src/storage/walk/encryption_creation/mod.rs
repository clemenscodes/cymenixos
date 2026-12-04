use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum EncryptionCreation {
    #[default]
    Absence,
    Presence,
}

impl Layer for EncryptionCreation {
    type Layer = ApplicationLayer;
}
