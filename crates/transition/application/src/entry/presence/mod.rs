use transition_core_entry::presence;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Presence {
    Absence,
    Link { target: String },
    Entry,
}

impl From<Presence> for presence::Presence {
    fn from(presence: Presence) -> Self {
        match presence {
            Presence::Absence => Self::Absence,
            Presence::Link { target } => Self::Link { target },
            Presence::Entry => Self::Entry,
        }
    }
}
