use core::fmt;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;

use transition_core_storage_disk::sector_size::SectorSize;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::kind::Kind;
use transition_core_storage_partition::name::Name;
use transition_core_storage_size::quantity::Quantity;
use transition_core_storage_size::share::Share;
use transition_core_storage_table::designation::Designation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Capacity {
        capacity: Quantity,
    },
    KindRefusal {
        partition_name: Name,
        kind: Kind,
        designation: Designation,
    },
    ForeignAbsence {
        partition_name: Name,
        identifier: Identifier,
    },
    Overflow {
        need: Quantity,
        capacity: Quantity,
    },
    Overlap {
        partition_name: Name,
    },
    Space {
        partition_name: Name,
        size: Quantity,
        space: Quantity,
    },
    ShareMinimum {
        partition_name: Name,
        share: Share,
        space: Quantity,
    },
    Exhaustion {
        partition_name: Name,
        predecessor_name: Name,
    },
    Limit {
        partition_name: Name,
        limit: Quantity,
        designation: Designation,
        sector_size: SectorSize,
        alternative: Designation,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Capacity { capacity } => {
                write!(formatter, "disk has {capacity}, too small for a table")
            }
            Self::KindRefusal {
                partition_name,
                kind,
                designation,
            } => write!(
                formatter,
                "partition {partition_name}: {kind} partition on an {designation} table"
            ),
            Self::ForeignAbsence {
                partition_name,
                identifier,
            } => write!(
                formatter,
                "foreign partition {partition_name} ({identifier}) absent from the existing table"
            ),
            Self::Overflow { need, capacity } => {
                write!(formatter, "partitions need {need}, disk has {capacity}")
            }
            Self::Overlap { partition_name } => write!(
                formatter,
                "foreign partition {partition_name} overlaps its predecessor"
            ),
            Self::Space {
                partition_name,
                size,
                space,
            } => write!(
                formatter,
                "partition {partition_name} needs {size}, free space {space}"
            ),
            Self::ShareMinimum {
                partition_name,
                share,
                space,
            } => write!(
                formatter,
                "partition {partition_name}: {share} of {space} is below 1 MiB"
            ),
            Self::Exhaustion {
                partition_name,
                predecessor_name,
            } => write!(
                formatter,
                "partition {partition_name} follows partition {predecessor_name} of 100%"
            ),
            Self::Limit {
                partition_name,
                limit,
                designation,
                sector_size,
                alternative,
            } => {
                let sector_byte_count = sector_size.byte_count();
                write!(
                    formatter,
                    "partition {partition_name} ends beyond {limit}, the limit of an \
                     {designation} table on {sector_byte_count} byte sectors, use a \
                     {alternative} pool"
                )
            }
        }
    }
}

impl core::error::Error for Error {}

impl Layer for Error {
    type Layer = DomainLayer;
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_overflow_states_the_need_and_the_capacity_in_units() {
        let error = Error::Overflow {
            need: Quantity::from(40 * 1024 * 1024 * 1024),
            capacity: Quantity::from(32 * 1024 * 1024 * 1024),
        };

        let text = error.to_string();

        assert_eq!(text, "partitions need 40 GiB, disk has 32 GiB");
    }

    #[test]
    fn a_limit_states_the_limit_and_the_alternative()
    -> Result<(), transition_core_storage_disk::Error> {
        let sector_size = SectorSize::try_from(512)?;
        let error = Error::Limit {
            partition_name: Name::from("home"),
            limit: Quantity::from(2 << 40),
            designation: Designation::from("mbr"),
            sector_size,
            alternative: Designation::from("gpt"),
        };

        let text = error.to_string();

        let expectation = "partition home ends beyond 2 TiB, the limit of an mbr table on 512 \
                           byte sectors, use a gpt pool";
        assert_eq!(text, expectation);
        Ok(())
    }
}
