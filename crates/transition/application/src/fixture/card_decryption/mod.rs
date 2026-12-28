use crate::card::decryption::CardDecryption;
use crate::card::decryption::decryption_reach::DecryptionReach;
use crate::card::decryption::parts::CardDecryptionParts;
use crate::fixture::activity_log::ActivityLogFixture;
use crate::fixture::card_notice::CardNoticeFixture;
use crate::fixture::clock::ClockFixture;
use crate::fixture::composition::CompositionFixture;
use crate::fixture::secret::decryption::SecretDecryptionFixture;
use crate::fixture::source::passphrase::PassphraseSourceFixture;

pub fn card_decryption_factory(
    reach: DecryptionReach,
    secret_decryption: SecretDecryptionFixture,
) -> CardDecryption<CompositionFixture> {
    CardDecryption::from(CardDecryptionParts {
        reach,
        secret_decryption,
        passphrase_source: PassphraseSourceFixture {
            passphrase: "123456".to_owned(),
        },
        card_notice: CardNoticeFixture::default(),
        clock: ClockFixture::default(),
        activity_log: ActivityLogFixture::default(),
    })
}
