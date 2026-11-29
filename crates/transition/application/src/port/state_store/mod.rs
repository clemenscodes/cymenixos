use transition_core_account::allocation::Allocation;
use transition_core_link::link::Link;

use crate::current_generation::CurrentGeneration;

pub trait StateStore {
    type Error: core::error::Error;

    fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error>;

    fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error>;

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error>;

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error>;

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error>;

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error>;
}
