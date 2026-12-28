pub mod parts;

use alloc::collections::BTreeMap;
use alloc::collections::BTreeSet;
use alloc::string::String;

use crate::Error;
use parts::AllocationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Allocation {
    identifiers: BTreeMap<String, u32>,
}

const FIRST_IDENTIFIER: u32 = 1000;
const LAST_SERVICE_IDENTIFIER: u32 = 999;
const FIRST_SERVICE_IDENTIFIER: u32 = 1;

impl From<BTreeMap<String, u32>> for Allocation {
    fn from(identifiers: BTreeMap<String, u32>) -> Self {
        Self { identifiers }
    }
}

fn try_check_fixed_identifiers(
    identifiers: &BTreeMap<String, u32>,
    fixed_identifiers: &BTreeMap<String, u32>,
) -> Result<(), Error> {
    for (account_name, identifier) in fixed_identifiers {
        let maybe_holder =
            identifiers
                .iter()
                .chain(fixed_identifiers)
                .find(|(holder_name, holder_identifier)| {
                    *holder_name != account_name && *holder_identifier == identifier
                });
        if let Some((holder_name, _)) = maybe_holder {
            return Err(Error::IdentifierCollision {
                account_name: account_name.clone(),
                identifier: *identifier,
                holder_name: holder_name.clone(),
            });
        }
    }
    Ok(())
}

impl TryFrom<AllocationParts> for Allocation {
    type Error = Error;

    fn try_from(parts: AllocationParts) -> Result<Self, Self::Error> {
        let AllocationParts {
            previous_allocation,
            account_names,
            service_account_names,
            group_names,
            fixed_identifiers,
        } = parts;
        let mut identifiers = previous_allocation.identifiers;
        try_check_fixed_identifiers(&identifiers, &fixed_identifiers)?;
        identifiers.extend(fixed_identifiers);
        let mut taken_identifiers: BTreeSet<u32> = identifiers.values().copied().collect();
        let mut sorted_names = account_names;
        sorted_names.sort();
        for account_name in sorted_names {
            if identifiers.contains_key(&account_name) {
                continue;
            }
            let maybe_candidate = (FIRST_IDENTIFIER..=u32::MAX)
                .find(|candidate| !taken_identifiers.contains(candidate));
            let Some(candidate) = maybe_candidate else {
                return Err(Error::IdentifierExhaustion { account_name });
            };
            identifiers.insert(account_name, candidate);
            taken_identifiers.insert(candidate);
        }
        let mut sorted_service_names = service_account_names;
        sorted_service_names.sort();
        let mut sorted_group_names = group_names;
        sorted_group_names.sort();
        for service_name in sorted_service_names.into_iter().chain(sorted_group_names) {
            if identifiers.contains_key(&service_name) {
                continue;
            }
            let maybe_candidate = (FIRST_SERVICE_IDENTIFIER..=LAST_SERVICE_IDENTIFIER)
                .rev()
                .find(|candidate| !taken_identifiers.contains(candidate));
            let Some(candidate) = maybe_candidate else {
                return Err(Error::IdentifierExhaustion {
                    account_name: service_name,
                });
            };
            identifiers.insert(service_name, candidate);
            taken_identifiers.insert(candidate);
        }
        Ok(Self { identifiers })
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
    use alloc::borrow::ToOwned;
    use alloc::format;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn new_accounts_receive_the_lowest_free_identifiers_from_1000_on() -> Result<(), Error> {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["clemens".to_owned(), "alice".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::try_from(parts)?;

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(alice, Some(1000));
        assert_eq!(clemens, Some(1001));
        Ok(())
    }

    #[test]
    fn an_identifier_is_retained_once_it_is_allocated() -> Result<(), Error> {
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

        let allocation = Allocation::try_from(parts)?;

        let alice = allocation.maybe_identifier("alice");
        let clemens = allocation.maybe_identifier("clemens");
        assert_eq!(clemens, Some(1000));
        assert_eq!(alice, Some(1001));
        Ok(())
    }

    #[test]
    fn an_account_that_leaves_retains_its_identifier_from_reuse() -> Result<(), Error> {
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

        let allocation = Allocation::try_from(parts)?;

        let alice = allocation.maybe_identifier("alice");
        assert_eq!(alice, Some(1001));
        Ok(())
    }

    #[test]
    fn a_service_account_receives_the_highest_free_identifier_below_1000() -> Result<(), Error> {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["alice".to_owned()],
            service_account_names: vec!["messagebus".to_owned(), "greeter".to_owned()],
            group_names: Vec::new(),
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::try_from(parts)?;

        let greeter = allocation.maybe_identifier("greeter");
        let messagebus = allocation.maybe_identifier("messagebus");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(greeter, Some(999));
        assert_eq!(messagebus, Some(998));
        assert_eq!(alice, Some(1000));
        Ok(())
    }

    #[test]
    fn a_fixed_identifier_takes_precedence_and_is_never_allocated_again() -> Result<(), Error> {
        let mut fixed_identifiers = BTreeMap::new();
        fixed_identifiers.insert("root".to_owned(), 0);
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["root".to_owned(), "alice".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers,
        };

        let allocation = Allocation::try_from(parts)?;

        let root = allocation.maybe_identifier("root");
        let alice = allocation.maybe_identifier("alice");
        assert_eq!(root, Some(0));
        assert_eq!(alice, Some(1000));
        Ok(())
    }

    #[test]
    fn a_group_receives_a_free_identifier_below_those_of_the_service_accounts() -> Result<(), Error>
    {
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["alice".to_owned()],
            service_account_names: vec!["messagebus".to_owned()],
            group_names: vec!["wheel".to_owned(), "video".to_owned()],
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::try_from(parts)?;

        let messagebus = allocation.maybe_identifier("messagebus");
        let video = allocation.maybe_identifier("video");
        let wheel = allocation.maybe_identifier("wheel");
        assert_eq!(messagebus, Some(999));
        assert_eq!(video, Some(998));
        assert_eq!(wheel, Some(997));
        Ok(())
    }

    #[test]
    fn a_fixed_identifier_that_another_account_has_is_an_error() {
        let mut previous_identifiers = BTreeMap::new();
        previous_identifiers.insert("bob".to_owned(), 1000);
        let previous_allocation = Allocation::from(previous_identifiers);
        let mut fixed_identifiers = BTreeMap::new();
        fixed_identifiers.insert("alice".to_owned(), 1000);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned(), "bob".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers,
        };

        let allocation = Allocation::try_from(parts);

        let expectation = Err(Error::IdentifierCollision {
            account_name: "alice".to_owned(),
            identifier: 1000,
            holder_name: "bob".to_owned(),
        });
        assert_eq!(allocation, expectation);
    }

    #[test]
    fn two_accounts_with_the_same_fixed_identifier_are_an_error() {
        let mut fixed_identifiers = BTreeMap::new();
        fixed_identifiers.insert("alice".to_owned(), 1000);
        fixed_identifiers.insert("bob".to_owned(), 1000);
        let parts = AllocationParts {
            previous_allocation: Allocation::default(),
            account_names: vec!["alice".to_owned(), "bob".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers,
        };

        let allocation = Allocation::try_from(parts);

        let expectation = Err(Error::IdentifierCollision {
            account_name: "alice".to_owned(),
            identifier: 1000,
            holder_name: "bob".to_owned(),
        });
        assert_eq!(allocation, expectation);
    }

    #[test]
    fn a_fixed_identifier_its_own_account_had_before_is_retained() -> Result<(), Error> {
        let mut previous_identifiers = BTreeMap::new();
        previous_identifiers.insert("alice".to_owned(), 1000);
        let previous_allocation = Allocation::from(previous_identifiers);
        let mut fixed_identifiers = BTreeMap::new();
        fixed_identifiers.insert("alice".to_owned(), 1000);
        let parts = AllocationParts {
            previous_allocation,
            account_names: vec!["alice".to_owned()],
            service_account_names: Vec::new(),
            group_names: Vec::new(),
            fixed_identifiers,
        };

        let allocation = Allocation::try_from(parts)?;

        assert_eq!(allocation.maybe_identifier("alice"), Some(1000));
        Ok(())
    }

    #[test]
    fn a_service_account_never_receives_the_identifier_0_and_is_an_error_once_none_is_free() {
        let mut previous_identifiers = BTreeMap::new();
        for identifier in 1..=LAST_SERVICE_IDENTIFIER {
            let service_name = format!("service{identifier}");
            previous_identifiers.insert(service_name, identifier);
        }
        let previous_allocation = Allocation::from(previous_identifiers);
        let parts = AllocationParts {
            previous_allocation,
            account_names: Vec::new(),
            service_account_names: vec!["messagebus".to_owned()],
            group_names: Vec::new(),
            fixed_identifiers: BTreeMap::new(),
        };

        let allocation = Allocation::try_from(parts);

        let expectation = Err(Error::IdentifierExhaustion {
            account_name: "messagebus".to_owned(),
        });
        assert_eq!(allocation, expectation);
    }
}
