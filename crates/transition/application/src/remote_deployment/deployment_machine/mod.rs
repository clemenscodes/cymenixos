use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DeploymentMachine {
    Realisation {
        generation: String,
        image: String,
        closure: String,
    },
    Configuration {
        location: String,
        build_arguments: Vec<String>,
    },
}

impl Layer for DeploymentMachine {
    type Layer = ApplicationLayer;
}
