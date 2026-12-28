use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub(crate) enum ContainerOwner {
    Partition,
    Volume,
}

impl Layer for ContainerOwner {
    type Layer = ApplicationLayer;
}
