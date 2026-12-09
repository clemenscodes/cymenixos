use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MachineArtifacts {
    pub generation: String,
    pub image: String,
    pub closure: String,
}

impl Layer for MachineArtifacts {
    type Layer = ApplicationLayer;
}
