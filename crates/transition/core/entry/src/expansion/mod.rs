pub mod parts;

use alloc::borrow::ToOwned;
use alloc::collections::BTreeSet;
use alloc::format;
use alloc::vec;
use alloc::vec::Vec;

use crate::content::Content;
use crate::entry::Entry;
use crate::entry::parts::EntryParts;
use crate::mode::Mode;
use parts::ExpansionParts;

const MIRROR_MODE: u32 = 0o755;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Expansion {
    entries: Vec<Entry>,
    unread_mirrors: Vec<Entry>,
}

impl From<ExpansionParts> for Expansion {
    fn from(parts: ExpansionParts) -> Self {
        let ExpansionParts {
            entries,
            entry_names,
        } = parts;
        let explicit_paths: BTreeSet<&str> = entries
            .iter()
            .filter(|entry| !matches!(entry.content(), Content::Mirror { .. }))
            .map(Entry::path)
            .collect();
        let mut expanded = Vec::new();
        let mut unread_mirrors = Vec::new();
        for entry in &entries {
            if !matches!(entry.content(), Content::Mirror { .. }) {
                expanded.push(entry.clone());
                continue;
            }
            let mut pending = vec![entry.clone()];
            while let Some(mirror) = pending.pop() {
                let Content::Mirror {
                    source: mirror_source,
                } = mirror.content()
                else {
                    continue;
                };
                let mirror_path = mirror.path();
                let mode = Mode::from(MIRROR_MODE);
                expanded.push(Entry::from(EntryParts {
                    path: mirror_path.to_owned(),
                    content: Content::Directory { mode },
                }));
                let Some(names) = entry_names.get(mirror_path) else {
                    unread_mirrors.push(mirror.clone());
                    continue;
                };
                for name in names {
                    let path = format!("{mirror_path}/{name}");
                    let source_path = format!("{mirror_source}/{name}");
                    let nested_prefix = format!("{path}/");
                    if explicit_paths.contains(path.as_str()) {
                        continue;
                    }
                    if explicit_paths
                        .iter()
                        .any(|explicit_path| explicit_path.starts_with(&nested_prefix))
                    {
                        pending.push(Entry::from(EntryParts {
                            path,
                            content: Content::Mirror {
                                source: source_path,
                            },
                        }));
                        continue;
                    }
                    expanded.push(Entry::from(EntryParts {
                        path,
                        content: Content::Link {
                            target: source_path,
                        },
                    }));
                }
            }
        }
        Self {
            entries: expanded,
            unread_mirrors,
        }
    }
}

impl Expansion {
    #[must_use]
    pub fn entries(&self) -> &[Entry] {
        &self.entries
    }

    #[must_use]
    pub fn unread_mirrors(&self) -> &[Entry] {
        &self.unread_mirrors
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::collections::BTreeMap;
    use alloc::string::String;

    mod fixture {
        use super::*;

        pub fn mirror_factory(path: &str, source: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Mirror {
                    source: source.to_owned(),
                },
            })
        }

        pub fn link_factory(path: &str, target: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Link {
                    target: target.to_owned(),
                },
            })
        }

        pub fn file_factory(path: &str, source: &str, mode: u32) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::File {
                    source: source.to_owned(),
                    mode: Mode::from(mode),
                    capabilities: None,
                },
            })
        }

        pub fn directory_factory(path: &str, mode: u32) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Directory {
                    mode: Mode::from(mode),
                },
            })
        }

        pub fn names_factory(names: &[&str]) -> Vec<String> {
            names.iter().copied().map(str::to_owned).collect()
        }
    }

    #[test]
    fn an_entry_that_is_no_mirror_stays_as_it_is() {
        let link = fixture::link_factory("/bin", "usr/bin");
        let parts = ExpansionParts {
            entries: vec![link.clone()],
            entry_names: BTreeMap::new(),
        };

        let expansion = Expansion::from(parts);

        assert_eq!(expansion.entries(), &[link]);
    }

    #[test]
    fn a_mirror_expands_into_a_directory_and_a_link_for_every_name() {
        let mirror = fixture::mirror_factory("/usr/bin", "/nix/store/a-programs/bin");
        let mut entry_names = BTreeMap::new();
        let names = fixture::names_factory(&["env", "sh"]);
        entry_names.insert("/usr/bin".to_owned(), names);
        let parts = ExpansionParts {
            entries: vec![mirror],
            entry_names,
        };

        let expansion = Expansion::from(parts);

        let expectation = vec![
            fixture::directory_factory("/usr/bin", 0o755),
            fixture::link_factory("/usr/bin/env", "/nix/store/a-programs/bin/env"),
            fixture::link_factory("/usr/bin/sh", "/nix/store/a-programs/bin/sh"),
        ];
        assert_eq!(expansion.entries(), expectation.as_slice());
    }

    #[test]
    fn an_explicit_entry_below_a_mirror_replaces_the_link_of_the_mirror() {
        let mirror = fixture::mirror_factory("/usr/bin", "/nix/store/a-programs/bin");
        let privileged = fixture::file_factory(
            "/usr/bin/unix_chkpwd",
            "/nix/store/b-linux-pam/bin/unix_chkpwd",
            0o4755,
        );
        let mut entry_names = BTreeMap::new();
        let names = fixture::names_factory(&["sh", "unix_chkpwd"]);
        entry_names.insert("/usr/bin".to_owned(), names);
        let parts = ExpansionParts {
            entries: vec![mirror, privileged.clone()],
            entry_names,
        };

        let expansion = Expansion::from(parts);

        let expectation = vec![
            fixture::directory_factory("/usr/bin", 0o755),
            fixture::link_factory("/usr/bin/sh", "/nix/store/a-programs/bin/sh"),
            privileged,
        ];
        assert_eq!(expansion.entries(), expectation.as_slice());
    }

    #[test]
    fn a_mirror_without_names_expands_into_its_directory_and_is_reported_as_unread() {
        let mirror = fixture::mirror_factory("/usr/bin", "/nix/store/a-programs/bin");
        let parts = ExpansionParts {
            entries: vec![mirror.clone()],
            entry_names: BTreeMap::new(),
        };

        let expansion = Expansion::from(parts);

        let expectation = vec![fixture::directory_factory("/usr/bin", 0o755)];
        assert_eq!(expansion.entries(), expectation.as_slice());
        assert_eq!(expansion.unread_mirrors(), &[mirror]);
    }

    #[test]
    fn an_explicit_entry_two_levels_below_a_mirror_turns_its_parent_into_a_mirror() {
        let mirror = fixture::mirror_factory("/usr/lib", "/nix/store/a-lib");
        let privileged = fixture::file_factory(
            "/usr/lib/polkit-1/polkit-agent-helper-1",
            "/nix/store/b-polkit/lib/polkit-1/polkit-agent-helper-1",
            0o4755,
        );
        let mut entry_names = BTreeMap::new();
        let library_names = fixture::names_factory(&["libc.so.6", "polkit-1"]);
        let polkit_names = fixture::names_factory(&["polkit-agent-helper-1", "polkitd"]);
        entry_names.insert("/usr/lib".to_owned(), library_names);
        entry_names.insert("/usr/lib/polkit-1".to_owned(), polkit_names);
        let parts = ExpansionParts {
            entries: vec![mirror, privileged.clone()],
            entry_names,
        };

        let expansion = Expansion::from(parts);

        let expectation = vec![
            fixture::directory_factory("/usr/lib", 0o755),
            fixture::link_factory("/usr/lib/libc.so.6", "/nix/store/a-lib/libc.so.6"),
            fixture::directory_factory("/usr/lib/polkit-1", 0o755),
            fixture::link_factory(
                "/usr/lib/polkit-1/polkitd",
                "/nix/store/a-lib/polkit-1/polkitd",
            ),
            privileged,
        ];
        assert_eq!(expansion.entries(), expectation.as_slice());
        assert_eq!(expansion.unread_mirrors(), &[]);
    }
}
