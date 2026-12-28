use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub enum ClosureSource {
    #[default]
    Store,
    Socket {
        path: String,
    },
    Network {
        derivation: String,
    },
}

impl Layer for ClosureSource {
    type Layer = ApplicationLayer;
}
