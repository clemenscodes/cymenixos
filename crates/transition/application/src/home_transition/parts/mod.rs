use crate::composition::Composition;

pub struct HomeTransitionParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub package_store: C::PackageStore,
    pub plan_runner: C::PlanRunner,
}
