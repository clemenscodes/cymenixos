use crate::composition::Composition;
use crate::fixture::account_database::AccountDatabaseFixture;
use crate::fixture::activity_log::ActivityLogFixture;
use crate::fixture::card_notice::CardNoticeFixture;
use crate::fixture::card_reader::CardReaderFixture;
use crate::fixture::clock::ClockFixture;
use crate::fixture::file_system::FileSystemFixture;
use crate::fixture::generation_comparison::GenerationComparisonFixture;
use crate::fixture::hash_function::HashFunctionFixture;
use crate::fixture::package_store::PackageStoreFixture;
use crate::fixture::privilege_elevation::PrivilegeElevationFixture;
use crate::fixture::profile_store::ProfileStoreFixture;
use crate::fixture::program_runner::ProgramRunnerFixture;
use crate::fixture::record_reader::RecordReaderFixture;
use crate::fixture::remote_host::RemoteHostFixture;
use crate::fixture::secret::decryption::SecretDecryptionFixture;
use crate::fixture::secret::encryption::SecretEncryptionFixture;
use crate::fixture::secret::extraction::SecretExtractionFixture;
use crate::fixture::source::broadcast::BroadcastSourceFixture;
use crate::fixture::source::passphrase::PassphraseSourceFixture;
use crate::fixture::source::reference::ReferenceSourceFixture;
use crate::fixture::state_store::StateStoreFixture;
use crate::fixture::volume_growth::VolumeGrowthFixture;
use crate::fixture::wake_sender::WakeSenderFixture;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct CompositionFixture;

impl Composition for CompositionFixture {
    type FileSystem = FileSystemFixture;
    type RecordReader = RecordReaderFixture;
    type StateStore = StateStoreFixture;
    type AccountDatabase = AccountDatabaseFixture;
    type ProfileStore = ProfileStoreFixture;
    type ProgramRunner = ProgramRunnerFixture;
    type PackageStore = PackageStoreFixture;
    type HashFunction = HashFunctionFixture;
    type ActivityLog = ActivityLogFixture;
    type VolumeGrowth = VolumeGrowthFixture;
    type RemoteHost = RemoteHostFixture;
    type WakeSender = WakeSenderFixture;
    type BroadcastSource = BroadcastSourceFixture;
    type CardReader = CardReaderFixture;
    type CardNotice = CardNoticeFixture;
    type Clock = ClockFixture;
    type PassphraseSource = PassphraseSourceFixture;
    type SecretDecryption = SecretDecryptionFixture;
    type SecretEncryption = SecretEncryptionFixture;
    type SecretExtraction = SecretExtractionFixture;
    type GenerationComparison = GenerationComparisonFixture;
    type PrivilegeElevation = PrivilegeElevationFixture;
    type ReferenceSource = ReferenceSourceFixture;
}

impl crate::storage::composition::StorageComposition for CompositionFixture {
    type DeclarationSource = crate::fixture::storage::storage_fake::StorageFake;
    type DiskFinder = crate::fixture::storage::storage_fake::StorageFake;
    type PartitionTable = crate::fixture::storage::storage_fake::StorageFake;
    type ContentReader = crate::fixture::storage::storage_fake::StorageFake;
    type SignatureEraser = crate::fixture::storage::storage_fake::StorageFake;
    type LayerTool = crate::fixture::storage::storage_fake::StorageFake;
    type ConsentSource = crate::fixture::storage::storage_fake::StorageFake;
    type KeyStore = crate::fixture::storage::storage_fake::StorageFake;
    type ClosureStore = crate::fixture::storage::storage_fake::StorageFake;
    type ClosureSupply = crate::fixture::storage::storage_fake::StorageFake;
    type MountTable = crate::fixture::storage::storage_fake::StorageFake;
    type TreeCopy = crate::fixture::storage::storage_fake::StorageFake;
    type ReportSink = crate::fixture::storage::storage_fake::StorageFake;
}
