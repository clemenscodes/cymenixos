use super::card_recipient::CardRecipient;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LocationRecipients {
    pub position: usize,
    pub recipients: Vec<CardRecipient>,
}
