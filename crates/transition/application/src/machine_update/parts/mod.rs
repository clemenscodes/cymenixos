use crate::composition::Composition;

pub struct MachineUpdateParts<C: Composition> {
    pub package_store: C::PackageStore,
    pub state_store: C::StateStore,
    pub generation_comparison: C::GenerationComparison,
    pub privilege_elevation: C::PrivilegeElevation,
}
