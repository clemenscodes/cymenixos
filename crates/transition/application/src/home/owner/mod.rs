use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct HomeOwner {
    pub home: String,
    pub identifier: u32,
}

impl Layer for HomeOwner {
    type Layer = ApplicationLayer;
}
