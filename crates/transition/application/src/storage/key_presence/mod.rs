use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum KeyPresence {
    Absence,
    Presence { path: String },
}

impl Layer for KeyPresence {
    type Layer = ApplicationLayer;
}
