use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::pool_name::PoolName;
use transition_core_storage_declaration::role::Role;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct DiskLocation {
    pub(crate) pool: PoolName,
    pub(crate) role: Role,
}

impl Layer for DiskLocation {
    type Layer = ApplicationLayer;
}
