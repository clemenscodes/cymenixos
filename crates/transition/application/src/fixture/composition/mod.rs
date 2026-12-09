use crate::composition::Composition;
use crate::fixture::account_database::AccountDatabaseFixture;
use crate::fixture::broadcast_source::BroadcastSourceFixture;
use crate::fixture::card_reader::CardReaderFixture;
use crate::fixture::file_system::FileSystemFixture;
use crate::fixture::generation_comparison::GenerationComparisonFixture;
use crate::fixture::package_store::PackageStoreFixture;
use crate::fixture::passphrase_source::PassphraseSourceFixture;
use crate::fixture::plan_runner::PlanRunnerFixture;
use crate::fixture::privilege_elevation::PrivilegeElevationFixture;
use crate::fixture::profile_store::ProfileStoreFixture;
use crate::fixture::record_reader::RecordReaderFixture;
use crate::fixture::reference_source::ReferenceSourceFixture;
use crate::fixture::remote_host::RemoteHostFixture;
use crate::fixture::secret_decryption::SecretDecryptionFixture;
use crate::fixture::secret_encryption::SecretEncryptionFixture;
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
    type PlanRunner = PlanRunnerFixture;
    type PackageStore = PackageStoreFixture;
    type VolumeGrowth = VolumeGrowthFixture;
    type RemoteHost = RemoteHostFixture;
    type WakeSender = WakeSenderFixture;
    type BroadcastSource = BroadcastSourceFixture;
    type CardReader = CardReaderFixture;
    type PassphraseSource = PassphraseSourceFixture;
    type SecretDecryption = SecretDecryptionFixture;
    type SecretEncryption = SecretEncryptionFixture;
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
    type MountTable = crate::fixture::storage::storage_fake::StorageFake;
    type TreePlacement = crate::fixture::storage::storage_fake::StorageFake;
    type ReportSink = crate::fixture::storage::storage_fake::StorageFake;
}
