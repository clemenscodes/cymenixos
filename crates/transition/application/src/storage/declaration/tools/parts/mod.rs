use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ToolsParts {
    pub probe: Option<Tool>,
    pub creation: Option<Tool>,
    pub growth: Option<Tool>,
    pub migration: Option<Tool>,
    pub shrinkage: Option<Tool>,
    pub mount: Option<Tool>,
    pub opening: Option<Tool>,
    pub closing: Option<Tool>,
}
