use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DevicePresence {
    Presence,
    Absence,
}

impl Layer for DevicePresence {
    type Layer = ApplicationLayer;
}
