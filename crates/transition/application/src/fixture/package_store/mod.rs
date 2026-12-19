use core::cell::RefCell;
use std::collections::BTreeMap;

use transition_core_package::closure::Closure;
use transition_core_package::package::Package;

use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::port::package_store::ConfigurationOutput;
use crate::port::package_store::ConfigurationRequest;
use crate::port::package_store::PackageStore;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PackageStoreFixture {
    configuration_generations: BTreeMap<String, String>,
    configurations: RefCell<Vec<ConfigurationRequest>>,
    packages: Vec<Package>,
    store_protections: RefCell<usize>,
}

impl PackageStoreFixture {
    pub fn push_package(&mut self, package: Package) {
        self.packages.push(package);
    }

    pub fn insert_configuration(&mut self, location: &str, generation: &str) {
        let owned_location = location.to_owned();
        let owned_generation = generation.to_owned();
        self.configuration_generations
            .insert(owned_location, owned_generation);
    }

    pub fn configurations(&self) -> Vec<ConfigurationRequest> {
        self.configurations.borrow().clone()
    }

    pub fn store_protections(&self) -> usize {
        *self.store_protections.borrow()
    }
}

impl PackageStore for PackageStoreFixture {
    type Error = FixtureError;

    fn store_directory(&self) -> &'static str {
        "/nix/store/"
    }

    fn try_realise_configuration(
        &self,
        configuration: &ConfigurationRequest,
    ) -> Result<String, Self::Error> {
        self.configurations.borrow_mut().push(configuration.clone());
        let location = configuration.location.clone().unwrap_or_default();
        let generation = self
            .configuration_generations
            .get(&location)
            .cloned()
            .ok_or_else(|| absence_error(&location))?;
        Ok(match configuration.output {
            ConfigurationOutput::Generation => generation,
            ConfigurationOutput::Closure => format!("{generation}-closure"),
            ConfigurationOutput::MemoryImage => format!("{generation}-memory"),
        })
    }

    fn try_read_closure(&self, _: &[String]) -> Result<Closure, Self::Error> {
        Ok(Closure::from(self.packages.clone()))
    }

    fn try_protect_store(&self) -> Result<(), Self::Error> {
        *self.store_protections.borrow_mut() += 1;
        Ok(())
    }
}
