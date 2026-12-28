use transition_core_storage_table::scheme::limit;

use crate::storage::table::designation::Designation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Limit {
    Unbounded,
    Bounded {
        sector_count: u64,
        alternative: Designation,
    },
}

impl From<Limit> for limit::Limit {
    fn from(limit: Limit) -> Self {
        match limit {
            Limit::Unbounded => Self::Unbounded,
            Limit::Bounded {
                sector_count,
                alternative,
            } => Self::Bounded {
                sector_count,
                alternative: alternative.into(),
            },
        }
    }
}

impl From<limit::Limit> for Limit {
    fn from(limit: limit::Limit) -> Self {
        match limit {
            limit::Limit::Unbounded => Self::Unbounded,
            limit::Limit::Bounded {
                sector_count,
                alternative,
            } => Self::Bounded {
                sector_count,
                alternative: alternative.into(),
            },
        }
    }
}
