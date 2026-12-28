use crate::entry::content::Content;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryParts {
    pub path: String,
    pub content: Content,
}
