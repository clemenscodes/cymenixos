#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CurrentHome {
    Machine,
    Profile { ordinal: u64 },
}
