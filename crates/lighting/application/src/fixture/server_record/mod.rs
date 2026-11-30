use lighting_core_lighting::controller::parts::ControllerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ServerRecord {
    pub controllers: Vec<ControllerParts>,
    pub requests: Vec<String>,
}
