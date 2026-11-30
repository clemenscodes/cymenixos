pub mod parts;

use std::collections::BTreeMap;
use std::collections::BTreeSet;

use parts::AllocationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Allocation {
    identifiers: BTreeMap<String, u32>,
}

const FIRST_IDENTIFIER: u32 = 1000;
const LAST_SERVICE_IDENTIFIER: u32 = 999;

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
            service_account_names,
            group_names,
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
        let mut service_candidate = LAST_SERVICE_IDENTIFIER;
        let mut sorted_service_names = service_account_names;
        sorted_service_names.sort();
        let mut sorted_group_names = group_names;
        sorted_group_names.sort();
        for service_name in sorted_service_names.into_iter().chain(sorted_group_names) {
            if identifiers.contains_key(&service_name) {
                continue;
            }
            while taken_identifiers.contains(&service_candidate) {
                service_candidate -= 1;
            }
            identifiers.insert(service_name, service_candidate);
            taken_identifiers.insert(service_candidate);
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
            service_account_names: Vec::new(),
            group_names: Vec::new(),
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
        let mut previous_identifiers = BTreeMap::new();
        previous_identifiers.insert("clemens".to_owned(), 1000);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned(), "clemens".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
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
        let mut previous_identifiers = BTreeMap::new();
        previous_identifiers.insert("bob".to_owned(), 1000);
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let alice = allocation.maybe_identifier("alice");
        assert_eq!(alice, Some(1001));
    }

    #[test]
    fn a_service_account_receives_the_highest_free_identifier_below_1000() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["alice".to_owned()],
            service_account_names: vec!["messagebus".to_owned(), "greeter".to_owned()],
            group_names: Vec::new(),
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let greeter = allocation.maybe_identifier("greeter");
        let messagebus = allocation.maybe_identifier("messagebus");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(greeter, Some(999));
        assert_eq!(messagebus, Some(998));
        assert_eq!(alice, Some(1000));
    }

    #[test]
    fn a_fixed_identifier_takes_precedence_and_is_never_allocated_again() {
        let mut fixed_identifiers = BTreeMap::new();
        fixed_identifiers.insert("root".to_owned(), 0);
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["root".to_owned(), "alice".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers,
        };

        let allocation = Allocation::from(parts);

        let root = allocation.maybe_identifier("root");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(root, Some(0));
        assert_eq!(alice, Some(1000));
    }

    #[test]
    fn a_group_receives_a_free_identifier_below_those_of_the_service_accounts() {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["alice".to_owned()],
            service_account_names: vec!["messagebus".to_owned()],
            group_names: vec!["wheel".to_owned(), "video".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::from(parts);

        let messagebus = allocation.maybe_identifier("messagebus");
        let video = allocation.maybe_identifier("video");
        let wheel = allocation.maybe_identifier("wheel");
        assert_eq!(messagebus, Some(999));
        assert_eq!(video, Some(998));
        assert_eq!(wheel, Some(997));
    }
}
