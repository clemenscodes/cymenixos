#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PlaintextAnswer {
    Plaintexts { plaintexts: Vec<Vec<u8>> },
    Failure { description: String },
}
