use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct Closing {
    pub(crate) tool: Tool,
    pub(crate) arguments: Vec<String>,
}

impl Layer for Closing {
    type Layer = ApplicationLayer;
}
