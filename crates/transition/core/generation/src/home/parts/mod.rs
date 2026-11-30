use transition_core_entry::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct HomeParts {
    pub account_name: String,
    pub entries: Vec<Entry>,
}
