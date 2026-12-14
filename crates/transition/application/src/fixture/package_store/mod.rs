use core::cell::RefCell;
use std::collections::BTreeMap;

use crate::fixture::error::FixtureError;
use crate::fixture::error::absence_error;
use crate::port::package_store::ConfigurationOutput;
use crate::port::package_store::ConfigurationRequest;
use crate::port::package_store::PackageStore;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PackageStoreFixture {
    generations: BTreeMap<String, String>,
    roots: RefCell<Vec<String>>,
    configuration_generations: BTreeMap<String, String>,
    configurations: RefCell<Vec<ConfigurationRequest>>,
}

impl PackageStoreFixture {
    pub fn insert_generation(&mut self, store_path: &str, generation: &str) {
        let owned_store_path = store_path.to_owned();
        let owned_generation = generation.to_owned();
        self.generations.insert(owned_store_path, owned_generation);
    }

    pub fn insert_configuration(&mut self, location: &str, generation: &str) {
        let owned_location = location.to_owned();
        let owned_generation = generation.to_owned();
        self.configuration_generations
            .insert(owned_location, owned_generation);
    }

    pub fn roots(&self) -> Vec<String> {
        self.roots.borrow().clone()
    }

    pub fn configurations(&self) -> Vec<ConfigurationRequest> {
        self.configurations.borrow().clone()
    }
}

impl PackageStore for PackageStoreFixture {
    type Error = FixtureError;

    fn store_directory(&self) -> &'static str {
        "/nix/store/"
    }

    fn try_realise_generation(&self, store_path: &str, root: &str) -> Result<String, Self::Error> {
        let generation = self
            .generations
            .get(store_path)
            .cloned()
            .ok_or_else(|| absence_error(store_path))?;
        let root_record = format!("{root} {generation}");
        self.roots.borrow_mut().push(root_record);
        Ok(generation)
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
}
