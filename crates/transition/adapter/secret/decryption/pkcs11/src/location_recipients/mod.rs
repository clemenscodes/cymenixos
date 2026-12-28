use transition_application::port::secret::decryption::card_recipient::CardRecipient;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LocationRecipients {
    pub position: usize,
    pub recipients: Vec<CardRecipient>,
}
