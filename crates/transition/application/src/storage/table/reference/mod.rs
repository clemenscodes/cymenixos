use transition_core_storage_table::reference;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Reference {
    #[default]
    Identifier,
    Label,
}

impl From<Reference> for reference::Reference {
    fn from(reference: Reference) -> Self {
        match reference {
            Reference::Identifier => Self::Identifier,
            Reference::Label => Self::Label,
        }
    }
}

impl From<reference::Reference> for Reference {
    fn from(reference: reference::Reference) -> Self {
        match reference {
            reference::Reference::Identifier => Self::Identifier,
            reference::Reference::Label => Self::Label,
        }
    }
}
