use transition_core_storage_table::scheme::reserve;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Reserve {
    Absence,
    Trailer {
        header_sector_count: u64,
        entry_byte_count: u64,
    },
}

impl From<Reserve> for reserve::Reserve {
    fn from(reserve: Reserve) -> Self {
        match reserve {
            Reserve::Absence => Self::Absence,
            Reserve::Trailer {
                header_sector_count,
                entry_byte_count,
            } => Self::Trailer {
                header_sector_count,
                entry_byte_count,
            },
        }
    }
}

impl From<reserve::Reserve> for Reserve {
    fn from(reserve: reserve::Reserve) -> Self {
        match reserve {
            reserve::Reserve::Absence => Self::Absence,
            reserve::Reserve::Trailer {
                header_sector_count,
                entry_byte_count,
            } => Self::Trailer {
                header_sector_count,
                entry_byte_count,
            },
        }
    }
}
