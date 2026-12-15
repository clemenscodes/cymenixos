use crate::card_reach::CardReach;

pub struct CardReaderParts<P, N> {
    pub reach: CardReach,
    pub passphrase_source: P,
    pub card_notice: N,
}
