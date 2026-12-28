use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RootLayerParts {
    pub name: LayerName,
    pub tools: Tools,
}
