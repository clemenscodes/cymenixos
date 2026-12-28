pub mod parts;

use alloc::borrow::ToOwned;
use alloc::collections::BTreeSet;
use alloc::vec::Vec;

use crate::content::Content;
use crate::entry::Entry;
use crate::operation::Operation;
use crate::presence::Presence;
use parts::SynchronizationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Synchronization {
    operations: Vec<Operation>,
}

fn depth(path: &str) -> usize {
    path.matches('/').count()
}

impl From<SynchronizationParts> for Synchronization {
    fn from(parts: SynchronizationParts) -> Self {
        let SynchronizationParts {
            desired_entries,
            previous_entries,
            presences,
        } = parts;
        let desired_paths: BTreeSet<&str> = desired_entries.iter().map(Entry::path).collect();
        let mut removals: Vec<&str> = previous_entries
            .iter()
            .filter(|entry| !matches!(entry.content(), Content::Directory { .. }))
            .map(Entry::path)
            .filter(|path| !desired_paths.contains(path))
            .collect();
        removals
            .sort_by(|left, right| depth(right).cmp(&depth(left)).then_with(|| right.cmp(left)));
        removals.dedup();
        let mut operations: Vec<Operation> = removals
            .into_iter()
            .map(|path| Operation::Removal {
                path: path.to_owned(),
            })
            .collect();
        let mut creations: Vec<&Entry> = desired_entries.iter().collect();
        creations.sort_by(|left, right| left.path().cmp(right.path()));
        for entry in creations {
            let presence = presences.get(entry.path()).unwrap_or(&Presence::Absence);
            if let Content::Link { target } = entry.content()
                && let Presence::Link { target: present } = presence
                && target == present
            {
                continue;
            }
            operations.push(Operation::Creation {
                entry: entry.clone(),
            });
        }
        Self { operations }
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
    use crate::entry::parts::EntryParts;
    use crate::mode::Mode;
    use alloc::collections::BTreeMap;
    use alloc::vec;

    mod fixture {
        use super::*;

        pub fn link_factory(path: &str, target: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Link {
                    target: target.to_owned(),
                },
            })
        }

        pub fn file_factory(path: &str, source: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::File {
                    source: source.to_owned(),
                    mode: Mode::from(0o644),
                    capabilities: None,
                },
            })
        }

        pub fn directory_factory(path: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Directory {
                    mode: Mode::from(0o755),
                },
            })
        }

        pub fn link_presence_factory(target: &str) -> Presence {
            Presence::Link {
                target: target.to_owned(),
            }
        }

        pub fn operations_factory(parts: SynchronizationParts) -> Vec<Operation> {
            Synchronization::from(parts).operations().to_vec()
        }

        pub fn removal_factory(path: &str) -> Operation {
            Operation::Removal {
                path: path.to_owned(),
            }
        }

        pub fn creation_factory(entry: &Entry) -> Operation {
            Operation::Creation {
                entry: entry.clone(),
            }
        }
    }

    #[test]
    fn an_absent_path_receives_its_link() {
        let link = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_entries: vec![link.clone()],
            previous_entries: Vec::new(),
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::creation_factory(&link)]);
    }

    #[test]
    fn a_link_that_already_points_to_its_target_needs_no_creation() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/b-hostname");
        let mut presences = BTreeMap::new();
        presences.insert("/etc/hostname".to_owned(), presence);
        let parts = SynchronizationParts {
            desired_entries: vec![desired],
            previous_entries: Vec::new(),
            presences,
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, Vec::new());
    }

    #[test]
    fn a_path_that_shows_another_link_is_replaced() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let presence = fixture::link_presence_factory("/nix/store/other");
        let mut presences = BTreeMap::new();
        presences.insert("/etc/hostname".to_owned(), presence);
        let parts = SynchronizationParts {
            desired_entries: vec![desired.clone()],
            previous_entries: Vec::new(),
            presences,
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::creation_factory(&desired)]);
    }

    #[test]
    fn a_path_that_shows_a_file_is_replaced_by_the_link() {
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let mut presences = BTreeMap::new();
        presences.insert("/etc/hostname".to_owned(), Presence::Entry);
        let parts = SynchronizationParts {
            desired_entries: vec![desired.clone()],
            previous_entries: Vec::new(),
            presences,
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::creation_factory(&desired)]);
    }

    #[test]
    fn a_file_is_written_again_whatever_the_path_shows() {
        let desired = fixture::file_factory("/etc/hostname", "/nix/store/b-hostname");
        let mut presences = BTreeMap::new();
        presences.insert("/etc/hostname".to_owned(), Presence::Entry);
        let parts = SynchronizationParts {
            desired_entries: vec![desired.clone()],
            previous_entries: vec![desired.clone()],
            presences,
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::creation_factory(&desired)]);
    }

    #[test]
    fn a_link_the_generation_no_longer_states_is_removed() {
        let previous = fixture::link_factory("/etc/motd", "/nix/store/a-motd");
        let parts = SynchronizationParts {
            desired_entries: Vec::new(),
            previous_entries: vec![previous],
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::removal_factory("/etc/motd")]);
    }

    #[test]
    fn a_file_the_generation_no_longer_states_is_removed_whatever_it_shows_now() {
        let previous = fixture::file_factory("/etc/motd", "/nix/store/a-motd");
        let mut presences = BTreeMap::new();
        presences.insert("/etc/motd".to_owned(), Presence::Entry);
        let parts = SynchronizationParts {
            desired_entries: Vec::new(),
            previous_entries: vec![previous],
            presences,
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::removal_factory("/etc/motd")]);
    }

    #[test]
    fn a_directory_the_generation_no_longer_states_is_retained() {
        let previous = fixture::directory_factory("/root");
        let parts = SynchronizationParts {
            desired_entries: Vec::new(),
            previous_entries: vec![previous],
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, Vec::new());
    }

    #[test]
    fn a_path_that_stays_stated_is_not_removed() {
        let previous = fixture::link_factory("/etc/hostname", "/nix/store/a-hostname");
        let desired = fixture::file_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_entries: vec![desired.clone()],
            previous_entries: vec![previous],
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        assert_eq!(operations, vec![fixture::creation_factory(&desired)]);
    }

    #[test]
    fn removals_come_first_and_the_deepest_path_goes_first() {
        let shallow = fixture::link_factory("/usr/bin", "/nix/store/a-bin");
        let deep = fixture::link_factory("/usr/bin/env", "/nix/store/a-bin/env");
        let desired = fixture::link_factory("/etc/hostname", "/nix/store/b-hostname");
        let parts = SynchronizationParts {
            desired_entries: vec![desired.clone()],
            previous_entries: vec![shallow, deep],
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        let expectation = vec![
            fixture::removal_factory("/usr/bin/env"),
            fixture::removal_factory("/usr/bin"),
            fixture::creation_factory(&desired),
        ];
        assert_eq!(operations, expectation);
    }

    #[test]
    fn creations_put_every_parent_before_its_children() {
        let child = fixture::link_factory("/usr/bin/env", "/nix/store/a-bin/env");
        let sibling = fixture::link_factory("/usr/bin-old", "/nix/store/a-old");
        let parent = fixture::directory_factory("/usr/bin");
        let parts = SynchronizationParts {
            desired_entries: vec![child.clone(), sibling.clone(), parent.clone()],
            previous_entries: Vec::new(),
            presences: BTreeMap::new(),
        };

        let operations = fixture::operations_factory(parts);

        let expectation = vec![
            fixture::creation_factory(&parent),
            fixture::creation_factory(&sibling),
            fixture::creation_factory(&child),
        ];
        assert_eq!(operations, expectation);
    }
}
