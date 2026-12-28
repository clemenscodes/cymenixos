use crate::card::race::CardRace;
use crate::composition::Composition;

pub struct RemoteUnlockParts<C: Composition> {
    pub remote_host: C::RemoteHost,
    pub card_race: CardRace<C>,
    pub passphrase_source: C::PassphraseSource,
    pub program_runner: C::ProgramRunner,
    pub activity_log: C::ActivityLog,
}
