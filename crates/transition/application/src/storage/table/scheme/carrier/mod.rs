use transition_core_storage_table::scheme::carrier;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Carrier {
    Table,
    Disk,
}

impl From<Carrier> for carrier::Carrier {
    fn from(carrier: Carrier) -> Self {
        match carrier {
            Carrier::Table => Self::Table,
            Carrier::Disk => Self::Disk,
        }
    }
}

impl From<carrier::Carrier> for Carrier {
    fn from(carrier: carrier::Carrier) -> Self {
        match carrier {
            carrier::Carrier::Table => Self::Table,
            carrier::Carrier::Disk => Self::Disk,
        }
    }
}
