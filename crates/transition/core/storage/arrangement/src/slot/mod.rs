use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::type_code::TypeCode;

use crate::arrangement::Arrangement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Slot {
    Partition { arrangement: Arrangement },
    Extension { extent: Extent, type_code: TypeCode },
}

impl Slot {
    #[must_use]
    pub fn extent(&self) -> Extent {
        match self {
            Self::Partition { arrangement } => arrangement.extent(),
            Self::Extension { extent, .. } => *extent,
        }
    }

    #[must_use]
    pub fn maybe_arrangement(&self) -> Option<&Arrangement> {
        match self {
            Self::Partition { arrangement } => Some(arrangement),
            Self::Extension { .. } => None,
        }
    }
}

impl Layer for Slot {
    type Layer = DomainLayer;
}

impl ValueObject for Slot {}
