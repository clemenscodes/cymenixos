use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::boot_code::BootCode;
use crate::disk_declaration::DiskDeclaration;
use crate::pool::Pool;
use crate::pool_name::PoolName;
use crate::root_layer::RootLayer;
use crate::unlocking::Unlocking;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeclarationParts {
    pub disks: Vec<DiskDeclaration>,
    pub pools: Vec<Pool>,
    pub unlocking: Option<Unlocking>,
    pub root_layers: Vec<RootLayer>,
    pub boot_code: BootCode,
    pub root_pool: PoolName,
}

impl Layer for DeclarationParts {
    type Layer = DomainLayer;
}

impl ValueObject for DeclarationParts {}
