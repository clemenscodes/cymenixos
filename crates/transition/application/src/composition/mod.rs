use crate::port::account_database::AccountDatabase;
use crate::port::file_system::FileSystem;
use crate::port::package_store::PackageStore;
use crate::port::plan_runner::PlanRunner;
use crate::port::profile_store::ProfileStore;
use crate::port::record_reader::RecordReader;
use crate::port::remote_host::RemoteHost;
use crate::port::state_store::StateStore;
use crate::port::volume_growth::VolumeGrowth;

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
}
