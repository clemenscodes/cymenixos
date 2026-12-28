#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct StorageJournal {
    pub runs: Vec<String>,
    pub erasures: Vec<String>,
    pub layouts: Vec<String>,
    pub lines: Vec<String>,
    pub losses: Vec<String>,
    pub entries: Vec<String>,
    pub stores: Vec<String>,
    pub trees: Vec<String>,
}
