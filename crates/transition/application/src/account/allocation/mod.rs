use std::collections::BTreeMap;

use transition_core_account::allocation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Allocation {
    allocation: allocation::Allocation,
}

impl From<BTreeMap<String, u32>> for Allocation {
    fn from(value: BTreeMap<String, u32>) -> Self {
        let allocation = allocation::Allocation::from(value);
        Self { allocation }
    }
}

impl Allocation {
    #[must_use]
    pub fn identifiers(&self) -> &BTreeMap<String, u32> {
        self.allocation.identifiers()
    }

    #[must_use]
    pub fn maybe_identifier(&self, account_name: &str) -> Option<u32> {
        self.allocation.maybe_identifier(account_name)
    }
}

impl From<Allocation> for allocation::Allocation {
    fn from(value: Allocation) -> Self {
        value.allocation
    }
}

impl From<allocation::Allocation> for Allocation {
    fn from(allocation: allocation::Allocation) -> Self {
        Self { allocation }
    }
}
