use crate::card::race::CardRace;
use crate::card::race::parts::CardRaceParts;
use crate::fixture::activity_log::ActivityLogFixture;
use crate::fixture::card_notice::CardNoticeFixture;
use crate::fixture::card_reader::CardReaderFixture;
use crate::fixture::clock::ClockFixture;
use crate::fixture::composition::CompositionFixture;
use crate::fixture::source::passphrase::PassphraseSourceFixture;
use crate::port::card_reader::card_reach::CardReach;

pub fn card_race_factory(
    reach: CardReach,
    card_reader: CardReaderFixture,
) -> CardRace<CompositionFixture> {
    CardRace::from(CardRaceParts {
        reach,
        card_reader,
        passphrase_source: PassphraseSourceFixture {
            passphrase: "123456".to_owned(),
        },
        card_notice: CardNoticeFixture::default(),
        clock: ClockFixture::default(),
        activity_log: ActivityLogFixture::default(),
    })
}
