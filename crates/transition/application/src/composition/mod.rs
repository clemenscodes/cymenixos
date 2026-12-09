use crate::port::account_database::AccountDatabase;
use crate::port::broadcast_source::BroadcastSource;
use crate::port::card_reader::CardReader;
use crate::port::file_system::FileSystem;
use crate::port::generation_comparison::GenerationComparison;
use crate::port::package_store::PackageStore;
use crate::port::passphrase_source::PassphraseSource;
use crate::port::plan_runner::PlanRunner;
use crate::port::privilege_elevation::PrivilegeElevation;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::reference_source::ReferenceSource;
use crate::port::remote_host::RemoteHost;
use crate::port::secret_decryption::SecretDecryption;
use crate::port::secret_encryption::SecretEncryption;
use crate::port::state_store::StateStore;
use crate::port::volume_growth::VolumeGrowth;
use crate::port::wake_sender::WakeSender;

pub trait Composition {
    type FileSystem: FileSystem;
    type RecordReader: RecordReader;
    type StateStore: StateStore;
    type AccountDatabase: AccountDatabase;
    type ProfileStore: ProfileStore;
    type PlanRunner: PlanRunner;
    type PackageStore: PackageStore;
    type VolumeGrowth: VolumeGrowth;
    type RemoteHost: RemoteHost;
    type WakeSender: WakeSender;
    type BroadcastSource: BroadcastSource;
    type CardReader: CardReader;
    type PassphraseSource: PassphraseSource;
    type SecretDecryption: SecretDecryption;
    type SecretEncryption: SecretEncryption;
    type GenerationComparison: GenerationComparison;
    type PrivilegeElevation: PrivilegeElevation;
    type ReferenceSource: ReferenceSource;
}
