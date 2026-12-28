use core::cell::RefCell;

use transition_core_account::allocation::Allocation;
use transition_core_entry::entry::Entry;
use transition_core_package::locations::PackageLocations;

use crate::current::generation::CurrentGeneration;
use crate::fixture::error::FixtureError;
use crate::port::state_store::StateStore;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct StateStoreFixture {
    managed_entries: RefCell<Vec<Entry>>,
    allocation: RefCell<Allocation>,
    current_generation: RefCell<Option<String>>,
    package_locations: RefCell<PackageLocations>,
    mounted_tree: RefCell<Option<String>>,
}

impl StateStoreFixture {
    pub fn push_managed_entry(&self, entry: Entry) {
        self.managed_entries.borrow_mut().push(entry);
    }

    pub fn managed_entries(&self) -> Vec<Entry> {
        self.managed_entries.borrow().clone()
    }

    pub fn maybe_current_generation(&self) -> Option<String> {
        self.current_generation.borrow().clone()
    }

    pub fn insert_mounted_tree(&self, tree: &str) {
        self.mounted_tree.replace(Some(tree.to_owned()));
    }

    pub fn insert_current_generation(&self, path: &str) {
        let current_generation = Some(path.to_owned());
        self.current_generation.replace(current_generation);
    }
}

impl StateStore for StateStoreFixture {
    type Error = FixtureError;

    fn try_read_managed_entries(&self) -> Result<Vec<Entry>, Self::Error> {
        let entries = self.managed_entries();
        Ok(entries)
    }

    fn try_write_managed_entries(&self, entries: &[Entry]) -> Result<(), Self::Error> {
        let managed_entries = entries.to_vec();
        self.managed_entries.replace(managed_entries);
        Ok(())
    }

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error> {
        let allocation = self.allocation.borrow().clone();
        Ok(allocation)
    }

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error> {
        let stored_allocation = allocation.clone();
        self.allocation.replace(stored_allocation);
        Ok(())
    }

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error> {
        let generation = match self.maybe_current_generation() {
            Some(path) => CurrentGeneration::Presence { path },
            None => CurrentGeneration::Absence,
        };
        Ok(generation)
    }

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
        let current_generation = Some(path.to_owned());
        self.current_generation.replace(current_generation);
        Ok(())
    }

    fn try_read_mounted_tree(&self) -> Result<Option<String>, Self::Error> {
        Ok(self.mounted_tree.borrow().clone())
    }

    fn try_read_package_locations(&self) -> Result<PackageLocations, Self::Error> {
        let locations = self.package_locations.borrow().clone();
        Ok(locations)
    }

    fn try_read_package_locations_below(&self, _: &str) -> Result<PackageLocations, Self::Error> {
        self.try_read_package_locations()
    }

    fn try_write_package_locations(&self, locations: &PackageLocations) -> Result<(), Self::Error> {
        let stored_locations = locations.clone();
        self.package_locations.replace(stored_locations);
        Ok(())
    }
}
