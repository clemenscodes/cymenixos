use crate::card::decryption::CardDecryption;
use crate::card::race::CardRace;
use crate::composition::Composition;

pub struct CardAccessParts<C: Composition> {
    pub card_race: CardRace<C>,
    pub program_runner: C::ProgramRunner,
    pub card_decryption: CardDecryption<C>,
    pub secret_encryption: C::SecretEncryption,
}
