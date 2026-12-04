use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) enum LayerKind {
    Plain,
    Encryption { shrinkage: Option<Tool> },
    Volume,
}

impl Layer for LayerKind {
    type Layer = ApplicationLayer;
}
