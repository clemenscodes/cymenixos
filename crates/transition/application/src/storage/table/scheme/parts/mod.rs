use crate::storage::table::designation::Designation;
use crate::storage::table::scheme::carrier::Carrier;
use crate::storage::table::scheme::identity::Identity;
use crate::storage::table::scheme::limit::Limit;
use crate::storage::table::scheme::reserve::Reserve;
use crate::storage::table::scheme::slots::Slots;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SchemeParts {
    pub designation: Designation,
    pub identity: Identity,
    pub reserve: Reserve,
    pub slots: Slots,
    pub limit: Limit,
    pub carrier: Carrier,
}
