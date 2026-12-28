use alloc::string::String;
use alloc::vec::Vec;

use crate::cost::Cost;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntryParts {
    pub instance_path: String,
    pub adapter_name: String,
    pub digest: String,
    pub adapter_cost: Cost,
    pub setting_costs: Vec<Cost>,
}
