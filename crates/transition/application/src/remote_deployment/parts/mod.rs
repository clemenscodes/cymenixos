use crate::card::race::CardRace;
use crate::storage::composition::StorageComposition;

pub struct RemoteDeploymentParts<C: StorageComposition> {
    pub remote_host: C::RemoteHost,
    pub package_store: C::PackageStore,
    pub declaration_source: C::DeclarationSource,
    pub card_race: CardRace<C>,
    pub passphrase_source: C::PassphraseSource,
    pub secret_encryption: C::SecretEncryption,
    pub program_runner: C::ProgramRunner,
    pub reference_source: C::ReferenceSource,
    pub wake_sender: C::WakeSender,
    pub broadcast_source: C::BroadcastSource,
    pub report_sink: C::ReportSink,
    pub record_reader: C::RecordReader,
    pub clock: C::Clock,
    pub activity_log: C::ActivityLog,
}
