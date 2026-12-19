pub mod parts;

use transition_core_permission::grant::Grant;
use transition_core_permission::principal::Principal;

use crate::Error;
use crate::composition::Composition;
use crate::current::generation::CurrentGeneration;
use crate::error::record_error;
use crate::error::state_error;
use crate::port::record_reader::RecordReader;
use crate::port::state_store::StateStore;
use crate::synchronizer::record_path;
use parts::RightsParts;

pub struct Rights<C: Composition> {
    record_reader: C::RecordReader,
    state_store: C::StateStore,
}

impl<C: Composition> From<RightsParts<C>> for Rights<C> {
    fn from(parts: RightsParts<C>) -> Self {
        let RightsParts {
            record_reader,
            state_store,
        } = parts;
        Self {
            record_reader,
            state_store,
        }
    }
}

impl<C: Composition> Rights<C> {
    pub fn try_list_account_grants(&self, account_name: &str) -> Result<Vec<Grant>, Error> {
        let grants = self.try_read_grants()?;
        let principal = Principal::Account {
            name: account_name.to_owned(),
        };
        let account_grants = grants
            .into_iter()
            .filter(|grant| grant.principal() == &principal)
            .collect();
        Ok(account_grants)
    }

    pub fn try_list_resource_grants(&self, resource_name: &str) -> Result<Vec<Grant>, Error> {
        let grants = self.try_read_grants()?;
        let resource_grants = grants
            .into_iter()
            .filter(|grant| grant.resource_name() == resource_name)
            .collect();
        Ok(resource_grants)
    }

    fn try_read_grants(&self) -> Result<Vec<Grant>, Error> {
        let current = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        let CurrentGeneration::Presence { path } = current else {
            return Err(Error::CurrentGenerationAbsence);
        };
        let places = self
            .state_store
            .try_read_package_places()
            .map_err(|error| state_error(&error))?;
        let generation = places.maybe_hierarchy_path(&path).unwrap_or(path);
        let manifest_path = record_path(&generation, "manifest");
        let manifest = self
            .record_reader
            .try_read_manifest(&manifest_path)
            .map_err(|error| record_error(&manifest_path, &error))?;
        let grants = manifest.grants().to_vec();
        Ok(grants)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_generation::manifest::Manifest;
    use transition_core_generation::manifest::parts::ManifestParts;
    use transition_core_permission::grant::parts::GrantParts;

    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::record_reader::RecordReaderFixture;
    use crate::fixture::state_store::StateStoreFixture;

    const GENERATION: &str = "/nix/store/a-generation/flavors/desktop";

    fn grant_factory(principal: Principal, resource_name: &str) -> Grant {
        let parts = GrantParts {
            principal,
            resource_name: resource_name.to_owned(),
            kind_name: resource_name.to_owned(),
            action_names: vec!["use".to_owned()],
            condition_description: None,
            role_name: None,
            mechanism_names: vec!["device_group".to_owned()],
        };
        Grant::from(parts)
    }

    fn rights_factory(current_generation: Option<&str>) -> Rights<CompositionFixture> {
        let alice = Principal::Account {
            name: "alice".to_owned(),
        };
        let bob = Principal::Account {
            name: "bob".to_owned(),
        };
        let grants = vec![
            grant_factory(alice, "kvm"),
            grant_factory(bob.clone(), "kvm"),
            grant_factory(bob, "audio"),
        ];
        let manifest_parts = ManifestParts {
            entries: Vec::new(),
            grants,
            homes: Vec::new(),
        };
        let manifest = Manifest::from(manifest_parts);
        let mut records = RecordReaderFixture::default();
        let manifest_path = format!("{GENERATION}/manifest");
        records.insert_manifest(&manifest_path, manifest);
        let state_store = StateStoreFixture::default();
        if let Some(path) = current_generation {
            state_store.insert_current_generation(path);
        }
        let parts = RightsParts {
            record_reader: records,
            state_store,
        };
        Rights::from(parts)
    }

    #[test]
    fn the_grants_of_a_generation_in_the_hierarchy_come_from_its_place_and_never_from_the_store()
    -> Result<(), Error> {
        let store_generation = "/nix/store/00000000000000000000000000000001-generation";
        let rights = rights_factory(Some(store_generation));
        let place = transition_core_package::place::PackagePlace::from(
            transition_core_package::place::PackagePlaceParts {
                digest: transition_core_package::digest::PackageDigest::from(&[0_u8; 32]),
                name: "generation".to_owned(),
            },
        );
        let place_path = place.path();
        let places = transition_core_package::places::PackagePlaces::from(
            std::collections::BTreeMap::from([(store_generation.to_owned(), place)]),
        );
        rights
            .state_store
            .try_write_package_places(&places)
            .map_err(|error| state_error(&error))?;
        let manifest = Manifest::from(ManifestParts {
            entries: Vec::new(),
            grants: vec![grant_factory(
                Principal::Account {
                    name: "carol".to_owned(),
                },
                "video",
            )],
            homes: Vec::new(),
        });
        let mut records = rights.record_reader.clone();
        records.insert_manifest(&format!("{place_path}/manifest"), manifest);
        let rights = Rights::<CompositionFixture>::from(RightsParts {
            record_reader: records,
            state_store: rights.state_store.clone(),
        });

        let grants = rights.try_list_account_grants("carol")?;

        assert_eq!(grants.len(), 1);
        Ok(())
    }

    #[test]
    fn the_grants_of_an_account_are_those_of_its_principal() {
        let current_generation = Some(GENERATION);
        let rights = rights_factory(current_generation);

        let outcome = rights.try_list_account_grants("bob");

        let resource_names = outcome.map(|grants| {
            grants
                .iter()
                .map(|grant| grant.resource_name().to_owned())
                .collect::<Vec<String>>()
        });
        assert_eq!(
            resource_names,
            Ok(vec!["kvm".to_owned(), "audio".to_owned()])
        );
    }

    #[test]
    fn the_grants_of_a_resource_name_every_principal_that_reaches_it() {
        let current_generation = Some(GENERATION);
        let rights = rights_factory(current_generation);

        let outcome = rights.try_list_resource_grants("kvm");

        let principal_names = outcome.map(|grants| {
            grants
                .iter()
                .map(|grant| grant.principal().name().to_owned())
                .collect::<Vec<String>>()
        });
        assert_eq!(
            principal_names,
            Ok(vec!["alice".to_owned(), "bob".to_owned()])
        );
    }

    #[test]
    fn a_machine_without_a_current_generation_lists_no_grant() {
        let current_generation = None;
        let rights = rights_factory(current_generation);

        let outcome = rights.try_list_account_grants("alice");

        assert_eq!(outcome, Err(Error::CurrentGenerationAbsence));
    }
}
