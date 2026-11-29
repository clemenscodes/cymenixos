use std::collections::BTreeMap;
use std::collections::BTreeSet;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Allocation {
    identifiers: BTreeMap<String, u32>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AllocationParts {
    pub previous_allocation: Allocation,
    pub account_names: Vec<String>,
    pub fixed_identifiers: BTreeMap<String, u32>,
}

const FIRST_IDENTIFIER: u32 = 1000;

impl From<BTreeMap<String, u32>> for Allocation {
    fn from(identifiers: BTreeMap<String, u32>) -> Self {
        Self { identifiers }
    }
}

impl From<AllocationParts> for Allocation {
    fn from(parts: AllocationParts) -> Self {
        let AllocationParts {
            previous_allocation,
            account_names,
            fixed_identifiers,
        } = parts;
        let mut identifiers = previous_allocation.identifiers;
        identifiers.extend(fixed_identifiers);
        let mut taken_identifiers: BTreeSet<u32> = identifiers.values().copied().collect();
        let mut candidate = FIRST_IDENTIFIER;
        let mut sorted_names = account_names;
        sorted_names.sort();
        for account_name in sorted_names {
            if identifiers.contains_key(&account_name) {
                continue;
            }
            while taken_identifiers.contains(&candidate) {
                candidate += 1;
            }
            identifiers.insert(account_name, candidate);
            taken_identifiers.insert(candidate);
        }
        Self { identifiers }
    }
}

impl Allocation {
    #[must_use]
    pub fn maybe_identifier(&self, account_name: &str) -> Option<u32> {
        self.identifiers.get(account_name).copied()
    }

    #[must_use]
    pub fn identifiers(&self) -> &BTreeMap<String, u32> {
        &self.identifiers
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn new_accounts_receive_the_lowest_free_identifiers_from_1000_on() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["clemens".to_owned(), "alice".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(alice, Some(1000));
        assert_eq!(clemens, Some(1001));
    }

    #[test]
    fn an_identifier_is_kept_once_it_is_allocated() {
        let previous_identifiers = BTreeMap::from([("clemens".to_owned(), 1000)]);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned(), "clemens".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(clemens, Some(1000));
        assert_eq!(alice, Some(1001));
    }

    #[test]
    fn an_account_that_leaves_keeps_its_identifier_from_reuse() {
        let previous_identifiers = BTreeMap::from([("bob".to_owned(), 1000)]);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        assert_eq!(alice, Some(1001));
    }

    #[test]
    fn a_fixed_identifier_takes_precedence_and_is_never_allocated_again() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["root".to_owned(), "alice".to_owned()],
            fixed_identifiers: BTreeMap::from([("root".to_owned(), 0)]),
        };

        let allocation = Allocation::from(parts);

        let root = allocation.maybe_identifier("root");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(root, Some(0));
        assert_eq!(alice, Some(1000));
    }
}
