use crate::composition::Composition;
use crate::fixture::account_database::AccountDatabaseFixture;
use crate::fixture::file_system::FileSystemFixture;
use crate::fixture::package_store::PackageStoreFixture;
use crate::fixture::plan_runner::PlanRunnerFixture;
use crate::fixture::profile_store::ProfileStoreFixture;
use crate::fixture::record_reader::RecordReaderFixture;
use crate::fixture::state_store::StateStoreFixture;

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
}
