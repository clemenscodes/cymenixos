#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardKeyParts<'point> {
    pub token: usize,
    pub identifier: Vec<u8>,
    pub point: &'point [u8],
}
