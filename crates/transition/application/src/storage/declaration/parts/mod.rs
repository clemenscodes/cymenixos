use crate::storage::declaration::boot_code::BootCode;
use crate::storage::declaration::disk_declaration::DiskDeclaration;
use crate::storage::declaration::pool::Pool;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::root_layer::RootLayer;
use crate::storage::declaration::unlocking::Unlocking;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeclarationParts {
    pub disks: Vec<DiskDeclaration>,
    pub pools: Vec<Pool>,
    pub unlocking: Option<Unlocking>,
    pub root_layers: Vec<RootLayer>,
    pub boot_code: BootCode,
    pub root_pool: PoolName,
}
