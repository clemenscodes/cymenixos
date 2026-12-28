#[derive(Clone, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TokenKeys {
    pub tokens: Vec<usize>,
    pub slot_text: String,
    pub serial_text: String,
}
