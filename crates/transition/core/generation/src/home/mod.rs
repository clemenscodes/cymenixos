pub mod parts;

use transition_core_entry::entry::Entry;

use parts::HomeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Home {
    account_name: String,
    entries: Vec<Entry>,
}

impl From<HomeParts> for Home {
    fn from(parts: HomeParts) -> Self {
        let HomeParts {
            account_name,
            entries,
        } = parts;
        Self {
            account_name,
            entries,
        }
    }
}

impl Home {
    #[must_use]
    pub fn account_name(&self) -> &str {
        &self.account_name
    }

    #[must_use]
    pub fn entries(&self) -> &[Entry] {
        &self.entries
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_entry::content::Content;
    use transition_core_entry::entry::parts::EntryParts;

    #[test]
    fn a_home_retains_its_account_and_every_managed_path() {
        let entry_parts = EntryParts {
            path: "/home/alice/.local/state/cymenixos/profile".to_owned(),
            content: Content::Link {
                target: "/nix/store/a-programs".to_owned(),
            },
        };
        let entry = Entry::from(entry_parts);
        let parts = HomeParts {
            account_name: "alice".to_owned(),
            entries: vec![entry.clone()],
        };

        let home = Home::from(parts);

        assert_eq!(home.account_name(), "alice");
        assert_eq!(home.entries(), [entry]);
    }
}
