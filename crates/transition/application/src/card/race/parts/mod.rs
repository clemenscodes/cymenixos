use crate::composition::Composition;
use crate::port::card_reader::card_reach::CardReach;

pub struct CardRaceParts<C: Composition> {
    pub reach: CardReach,
    pub card_reader: C::CardReader,
    pub passphrase_source: C::PassphraseSource,
    pub card_notice: C::CardNotice,
    pub clock: C::Clock,
    pub activity_log: C::ActivityLog,
}
