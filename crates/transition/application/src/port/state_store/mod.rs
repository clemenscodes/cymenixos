use crate::account::allocation::Allocation;
use crate::current::generation::CurrentGeneration;
use crate::entry::Entry;
use crate::package::locations::PackageLocations;

pub trait StateStore {
    type Error: core::error::Error;

    fn try_read_managed_entries(&self) -> Result<Vec<Entry>, Self::Error>;

    fn try_write_managed_entries(&self, entries: &[Entry]) -> Result<(), Self::Error>;

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error>;

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error>;

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error>;

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error>;

    fn try_read_package_locations(&self) -> Result<PackageLocations, Self::Error>;

    fn try_read_package_locations_below(&self, root: &str)
    -> Result<PackageLocations, Self::Error>;

    fn try_write_package_locations(&self, locations: &PackageLocations) -> Result<(), Self::Error>;

    fn try_read_mounted_tree(&self) -> Result<Option<String>, Self::Error>;
}
