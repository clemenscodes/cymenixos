use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::type_code::TypeCode;

use crate::placement::Placement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Slot {
    Partition { placement: Placement },
    Extension { extent: Extent, type_code: TypeCode },
}

impl Slot {
    #[must_use]
    pub fn extent(&self) -> Extent {
        match self {
            Self::Partition { placement } => placement.extent(),
            Self::Extension { extent, .. } => *extent,
        }
    }

    #[must_use]
    pub fn maybe_placement(&self) -> Option<&Placement> {
        match self {
            Self::Partition { placement } => Some(placement),
            Self::Extension { .. } => None,
        }
    }
}

impl Layer for Slot {
    type Layer = DomainLayer;
}

impl ValueObject for Slot {}
