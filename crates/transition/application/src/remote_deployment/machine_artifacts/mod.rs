use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MachineArtifacts {
    pub generation: String,
    pub image: String,
    pub closure: String,
}

impl Layer for MachineArtifacts {
    type Layer = ApplicationLayer;
}
