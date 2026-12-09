use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootCodeRequest {
    pub generation: String,
}

impl Layer for BootCodeRequest {
    type Layer = ApplicationLayer;
}
