#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct CardKeys {
    pub keys: Vec<String>,
    pub sealing_words: Vec<String>,
}
