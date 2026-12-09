use crate::storage::composition::StorageComposition;

pub struct KeyAdmissionParts<C: StorageComposition> {
    pub state_store: C::StateStore,
    pub declaration_source: C::DeclarationSource,
    pub layer_tool: C::LayerTool,
}
