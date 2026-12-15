use crate::composition::Composition;
use crate::machine_root::MachineRoot;

pub struct TransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub record_reader: C::RecordReader,
    pub state_store: C::StateStore,
    pub account_database: C::AccountDatabase,
    pub profile_store: C::ProfileStore,
    pub program_runner: C::ProgramRunner,
    pub volume_growth: C::VolumeGrowth,
    pub package_store: C::PackageStore,
    pub hash_function: C::HashFunction,
    pub activity_log: C::ActivityLog,
    pub root: MachineRoot,
}
