pub mod capabilities;
pub mod content;
pub mod mode;
pub mod operation;
pub mod parts;
pub mod presence;
pub mod value_error;

use transition_core_entry::entry;

use crate::entry::content::Content;
use parts::EntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Entry {
    path: String,
    content: Content,
}

impl From<EntryParts> for Entry {
    fn from(parts: EntryParts) -> Self {
        let EntryParts { path, content } = parts;
        Self { path, content }
    }
}

impl Entry {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn content(&self) -> &Content {
        &self.content
    }
}

impl From<Entry> for entry::Entry {
    fn from(entry: Entry) -> Self {
        let Entry { path, content } = entry;
        Self::from(entry::parts::EntryParts {
            path,
            content: content.into(),
        })
    }
}

impl From<entry::Entry> for Entry {
    fn from(entry: entry::Entry) -> Self {
        let entry::parts::EntryParts { path, content } = entry.into();
        Self {
            path,
            content: content.into(),
        }
    }
}
