use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::role::Role;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct DiskLocation {
    pub(crate) pool: PoolName,
    pub(crate) role: Role,
}

impl Layer for DiskLocation {
    type Layer = ApplicationLayer;
}
