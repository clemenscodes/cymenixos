#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum ValueEncryption {
    Sealed,
    Plain,
}
