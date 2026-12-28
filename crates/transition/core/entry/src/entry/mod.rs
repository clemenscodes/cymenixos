pub mod parts;

use alloc::string::String;

use crate::content::Content;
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

impl From<Entry> for EntryParts {
    fn from(entry: Entry) -> Self {
        let Entry { path, content } = entry;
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
