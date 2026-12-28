#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PinTries {
    Plenty,
    Low,
    Final,
    Locked,
}
