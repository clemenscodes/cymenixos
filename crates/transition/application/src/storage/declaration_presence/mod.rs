use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum DeclarationPresence {
    Presence,
    Absence,
}

impl Layer for DeclarationPresence {
    type Layer = ApplicationLayer;
}
