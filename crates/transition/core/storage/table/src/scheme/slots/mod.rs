use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Slots {
    Unbounded,
    Bounded {
        slot_count: usize,
        extension: TypeCode,
    },
}

impl Slots {
    #[must_use]
    pub fn primary_count(&self, partition_count: usize) -> usize {
        match self {
            Self::Unbounded => partition_count,
            Self::Bounded { slot_count, .. } => {
                if partition_count > *slot_count {
                    slot_count.saturating_sub(1)
                } else {
                    partition_count
                }
            }
        }
    }

    #[must_use]
    pub fn maybe_extension(&self) -> Option<&TypeCode> {
        match self {
            Self::Unbounded => None,
            Self::Bounded { extension, .. } => Some(extension),
        }
    }

    #[must_use]
    pub fn position(&self, partition_count: usize, index: usize) -> usize {
        let primary_count = self.primary_count(partition_count);
        if index < primary_count {
            index + 1
        } else {
            index + 2
        }
    }
}

impl Layer for Slots {
    type Layer = DomainLayer;
}

impl ValueObject for Slots {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn four_slots_take_four_partitions_as_primaries() {
        let slots = Slots::Bounded {
            slot_count: 4,
            extension: TypeCode::from("5"),
        };

        let positions: Vec<usize> = (0..4).map(|index| slots.position(4, index)).collect();

        assert_eq!(positions, vec![1, 2, 3, 4]);
    }

    #[test]
    fn a_fifth_partition_turns_the_fourth_slot_into_an_extension() {
        let slots = Slots::Bounded {
            slot_count: 4,
            extension: TypeCode::from("5"),
        };

        let positions: Vec<usize> = (0..6).map(|index| slots.position(6, index)).collect();

        assert_eq!(slots.primary_count(6), 3);
        assert_eq!(positions, vec![1, 2, 3, 5, 6, 7]);
    }

    #[test]
    fn unbounded_slots_number_every_partition_in_order() {
        let slots = Slots::Unbounded;

        let positions: Vec<usize> = (0..6).map(|index| slots.position(6, index)).collect();

        assert_eq!(positions, vec![1, 2, 3, 4, 5, 6]);
    }
}
