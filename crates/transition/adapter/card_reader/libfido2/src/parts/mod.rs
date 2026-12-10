use crate::card_reach::CardReach;

pub struct CardReaderParts<P> {
    pub reach: CardReach,
    pub passphrase_source: P,
}
