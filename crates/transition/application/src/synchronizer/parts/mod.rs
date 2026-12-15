use crate::composition::Composition;

pub(crate) struct SynchronizerParts<'ports, C: Composition> {
    pub file_system: &'ports C::FileSystem,
    pub record_reader: &'ports C::RecordReader,
    pub state_store: &'ports C::StateStore,
    pub profile_store: &'ports C::ProfileStore,
    pub program_runner: &'ports C::ProgramRunner,
    pub package_store: &'ports C::PackageStore,
    pub hash_function: &'ports C::HashFunction,
    pub activity_log: &'ports C::ActivityLog,
}
