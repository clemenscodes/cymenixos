pub mod parts;

use transition_core_generation::manifest;

use crate::generation::cost::Cost;
use crate::generation::home::Home;
use crate::generation::manifest_entry::ManifestEntry;
use crate::permission::grant::Grant;
use parts::ManifestParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Manifest {
    entries: Vec<ManifestEntry>,
    grants: Vec<Grant>,
    homes: Vec<Home>,
}

impl From<ManifestParts> for Manifest {
    fn from(parts: ManifestParts) -> Self {
        let ManifestParts {
            entries,
            grants,
            homes,
        } = parts;
        Self {
            entries,
            grants,
            homes,
        }
    }
}

impl From<&Manifest> for manifest::Manifest {
    fn from(manifest: &Manifest) -> Self {
        let entries: Vec<_> = manifest.entries.iter().cloned().map(Into::into).collect();
        Self::from(entries)
    }
}

impl Manifest {
    #[must_use]
    pub fn grants(&self) -> &[Grant] {
        &self.grants
    }

    #[must_use]
    pub fn homes(&self) -> &[Home] {
        &self.homes
    }

    #[must_use]
    pub fn change_cost(&self, next: &Self) -> Cost {
        let current_manifest = manifest::Manifest::from(self);
        let next_manifest = manifest::Manifest::from(next);
        Cost::from(current_manifest.change_cost(&next_manifest))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::generation::home::parts::HomeParts;
    use crate::permission::grant::parts::GrantParts;
    use crate::permission::principal::Principal;

    #[test]
    fn a_manifest_records_its_grants() {
        let principal = Principal::Account {
            name: "alice".to_owned(),
        };
        let grant_parts = GrantParts {
            principal,
            resource_name: "kvm".to_owned(),
            kind_name: "kvm".to_owned(),
            action_names: vec!["use".to_owned()],
            condition_description: None,
            role_name: None,
            mechanism_names: vec!["device_group".to_owned()],
        };
        let grant = Grant::from(grant_parts);
        let parts = ManifestParts {
            entries: Vec::new(),
            grants: vec![grant.clone()],
            homes: Vec::new(),
        };

        let manifest = Manifest::from(parts);

        assert_eq!(manifest.grants(), [grant]);
    }

    #[test]
    fn a_manifest_records_the_home_of_every_account() {
        let home_parts = HomeParts {
            account_name: "alice".to_owned(),
            entries: Vec::new(),
        };
        let home = Home::from(home_parts);
        let parts = ManifestParts {
            entries: Vec::new(),
            grants: Vec::new(),
            homes: vec![home.clone()],
        };

        let manifest = Manifest::from(parts);

        assert_eq!(manifest.homes(), [home]);
    }
}
