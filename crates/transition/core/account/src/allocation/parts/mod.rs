use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

use crate::allocation::Allocation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AllocationParts {
    pub previous_allocation: Allocation,
    pub account_names: Vec<String>,
    pub service_account_names: Vec<String>,
    pub group_names: Vec<String>,
    pub fixed_identifiers: BTreeMap<String, u32>,
}
