use transition_core_storage_table::scheme::identity;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Identity {
    Stored,
    Positional,
}

impl From<Identity> for identity::Identity {
    fn from(identity: Identity) -> Self {
        match identity {
            Identity::Stored => Self::Stored,
            Identity::Positional => Self::Positional,
        }
    }
}

impl From<identity::Identity> for Identity {
    fn from(identity: identity::Identity) -> Self {
        match identity {
            identity::Identity::Stored => Self::Stored,
            identity::Identity::Positional => Self::Positional,
        }
    }
}
