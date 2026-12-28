use transition_core_storage_table::scheme;

pub mod carrier;
pub mod identity;
pub mod limit;
pub mod parts;
pub mod reserve;
pub mod slots;

use crate::storage::table::designation::Designation;
use carrier::Carrier;
use identity::Identity;
use limit::Limit;
use parts::SchemeParts;
use reserve::Reserve;
use slots::Slots;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Scheme {
    designation: Designation,
    identity: Identity,
    reserve: Reserve,
    slots: Slots,
    limit: Limit,
    carrier: Carrier,
}

impl From<SchemeParts> for Scheme {
    fn from(parts: SchemeParts) -> Self {
        let SchemeParts {
            designation,
            identity,
            reserve,
            slots,
            limit,
            carrier,
        } = parts;
        Self {
            designation,
            identity,
            reserve,
            slots,
            limit,
            carrier,
        }
    }
}

impl Scheme {
    #[must_use]
    pub fn designation(&self) -> &Designation {
        &self.designation
    }

    #[must_use]
    pub fn identity(&self) -> Identity {
        self.identity
    }

    #[must_use]
    pub fn reserve(&self) -> Reserve {
        self.reserve
    }

    #[must_use]
    pub fn slots(&self) -> &Slots {
        &self.slots
    }

    #[must_use]
    pub fn limit(&self) -> &Limit {
        &self.limit
    }

    #[must_use]
    pub fn carrier(&self) -> Carrier {
        self.carrier
    }
}

impl From<Scheme> for scheme::Scheme {
    fn from(scheme: Scheme) -> Self {
        let Scheme {
            designation,
            identity,
            reserve,
            slots,
            limit,
            carrier,
        } = scheme;
        Self::from(scheme::parts::SchemeParts {
            designation: designation.into(),
            identity: identity.into(),
            reserve: reserve.into(),
            slots: slots.into(),
            limit: limit.into(),
            carrier: carrier.into(),
        })
    }
}

impl From<scheme::Scheme> for Scheme {
    fn from(scheme: scheme::Scheme) -> Self {
        let scheme::parts::SchemeParts {
            designation,
            identity,
            reserve,
            slots,
            limit,
            carrier,
        } = scheme.into();
        Self {
            designation: designation.into(),
            identity: identity.into(),
            reserve: reserve.into(),
            slots: slots.into(),
            limit: limit.into(),
            carrier: carrier.into(),
        }
    }
}
