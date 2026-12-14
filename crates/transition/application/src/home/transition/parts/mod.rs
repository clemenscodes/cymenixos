use crate::composition::Composition;

pub struct HomeTransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub package_store: C::PackageStore,
    pub program_runner: C::ProgramRunner,
}
