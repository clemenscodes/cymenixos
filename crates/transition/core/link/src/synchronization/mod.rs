use std::collections::BTreeMap;

use crate::Error;
use crate::link::Link;
use crate::operation::Operation;
use crate::presence::Presence;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Synchronization {
    operations: Vec<Operation>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SynchronizationParts {
    pub desired_links: Vec<Link>,
    pub previous_links: Vec<Link>,
    pub presences: BTreeMap<String, Presence>,
}

impl TryFrom<SynchronizationParts> for Synchronization {
    type Error = Vec<Error>;

    fn try_from(parts: SynchronizationParts) -> Result<Self, Self::Error> {
        let SynchronizationParts {
            desired_links,
            previous_links,
            presences,
        } = parts;
        let previous_targets: BTreeMap<&str, &str> = previous_links
            .iter()
            .map(|link| (link.path(), link.target()))
            .collect();
        let desired_paths: Vec<&str> = desired_links.iter().map(Link::path).collect();
        let mut operations = Vec::new();
        let mut errors = Vec::new();
        for link in &desired_links {
            let path = link.path();
            let presence = presences.get(path).unwrap_or(&Presence::Absence);
            let maybe_previous_target = previous_targets.get(path).copied();
            match presence {
                Presence::Absence => {
                    let creation_link = link.clone();
                    operations.push(Operation::Creation {
                        link: creation_link,
                    });
                }
                Presence::Link { target } if target == link.target() => {}
                Presence::Link { target } if Some(target.as_str()) == maybe_previous_target => {
                    let replacement_link = link.clone();
                    operations.push(Operation::Replacement {
                        link: replacement_link,
                    });
                }
                Presence::Link { .. } | Presence::Entry => {
                    let error_path = path.to_owned();
                    let error = match maybe_previous_target {
                        Some(_) => Error::ManualChange { path: error_path },
                        None => Error::ForeignEntry { path: error_path },
                    };
                    errors.push(error);
                }
            }
        }
        for previous_link in &previous_links {
            let path = previous_link.path();
            if desired_paths.contains(&path) {
                continue;
            }
            let presence = presences.get(path).unwrap_or(&Presence::Absence);
            match presence {
                Presence::Absence => {}
                Presence::Link { target } if target == previous_link.target() => {
                    let removal_path = path.to_owned();
                    operations.push(Operation::Removal { path: removal_path });
                }
                Presence::Link { .. } | Presence::Entry => {
                    let error_path = path.to_owned();
                    errors.push(Error::ManualChange { path: error_path });
                }
            }
        }
        if errors.is_empty() {
            Ok(Self { operations })
        } else {
            Err(errors)
        }
    }
}

impl Synchronization {
    #[must_use]
    pub fn operations(&self) -> &[Operation] {
        &self.operations
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::link::LinkParts;

    mod fixture {
        use super::*;

        pub fn link_factory(path: &str, target: &str) -> Link {
            let parts = LinkParts {
                path: path.to_owned(),
                target: target.to_owned(),
            };
            Link::from(parts)
        }

        pub fn link_presence_factory(target: &str) -> Presence {
            Presence::Link {
                target: target.to_owned(),
            }
        }
    }

    #[test]
    fn an_absent_path_receives_its_link() {
        let link = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![link.clone()],
            previous_links: Vec::new(),
            presences: BTreeMap::new(),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(operations, Ok(vec![Operation::Creation { link }]));
    }

    #[test]
    fn a_link_of_the_previous_generation_is_replaced() {
        let previous = fixture::link_factory("/etc/hostname", "/nix/store/a-hostname");
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/a-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired.clone()],
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/hostname".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(
            operations,
            Ok(vec![Operation::Replacement { link: desired }])
        );
    }

    #[test]
    fn a_link_already_in_place_needs_no_operation() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: Vec::new(),
            presences: BTreeMap::from([("/etc/hostname".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        assert_eq!(operations, Ok(Vec::new()));
    }

    #[test]
    fn a_link_the_generation_no_longer_states_is_removed() {
        let previous = fixture::link_factory("/etc/motd", "/nix/store/a-motd");
        let presence = fixture::link_presence_factory("/nix/store/a-motd");
        let parts = SynchronizationParts {
            desired_links: Vec::new(),
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/motd".to_owned(), presence)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let operations = synchronization.map(|value| value.operations().to_vec());
        let expectation = vec![Operation::Removal {
            path: "/etc/motd".to_owned(),
        }];
        assert_eq!(operations, Ok(expectation));
    }

    #[test]
    fn a_managed_path_changed_by_hand_is_an_error() {
        let previous = fixture::link_factory("/etc/hostname", "/nix/store/a-hostname");
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: vec![previous],
            presences: BTreeMap::from([("/etc/hostname".to_owned(), Presence::Entry)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let expectation = Err(vec![Error::ManualChange {
            path: "/etc/hostname".to_owned(),
        }]);
        assert_eq!(synchronization, expectation);
    }

    #[test]
    fn a_foreign_entry_on_a_path_that_becomes_managed_is_an_error() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_links: vec![desired],
            previous_links: Vec::new(),
            presences: BTreeMap::from([("/etc/hostname".to_owned(), Presence::Entry)]),
        };

        let synchronization = Synchronization::try_from(parts);

        let expectation = Err(vec![Error::ForeignEntry {
            path: "/etc/hostname".to_owned(),
        }]);
        assert_eq!(synchronization, expectation);
    }
}
