use alloc::string::String;

use crate::content::Content;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryParts {
    pub path: String,
    pub content: Content,
}
