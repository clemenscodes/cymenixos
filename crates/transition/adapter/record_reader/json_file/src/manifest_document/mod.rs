mod grant;
mod instance;

use std::collections::BTreeMap;

use serde::Deserialize;
use transition_core_entry::Error;
use transition_core_entry::entry::Entry;
use transition_core_generation::home::Home;
use transition_core_generation::home::parts::HomeParts;
use transition_core_generation::manifest::Manifest;
use transition_core_generation::manifest::parts::ManifestParts;

use crate::entry_document::EntryDocument;
use grant::GrantDocument;
use instance::InstanceDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ManifestDocument {
    instances: Vec<InstanceDocument>,
    grants: Vec<GrantDocument>,
    homes: BTreeMap<String, Vec<EntryDocument>>,
}

impl TryFrom<ManifestDocument> for Manifest {
    type Error = Error;

    fn try_from(document: ManifestDocument) -> Result<Self, Self::Error> {
        let ManifestDocument {
            instances,
            grants,
            homes: home_documents,
        } = document;
        let homes = home_documents
            .into_iter()
            .map(|(account_name, entry_documents)| {
                let entries = entry_documents
                    .into_iter()
                    .map(Entry::try_from)
                    .collect::<Result<Vec<Entry>, Error>>()?;
                let parts = HomeParts {
                    account_name,
                    entries,
                };
                Ok(Home::from(parts))
            })
            .collect::<Result<Vec<Home>, Error>>()?;
        let parts = ManifestParts {
            entries: instances.into_iter().map(Into::into).collect(),
            grants: grants.into_iter().map(Into::into).collect(),
            homes,
        };
        Ok(Self::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const INSTANCES: &str = r#""instances": [{"instance_path": "flavors.console.startup.kernel", "adapter_name": "linux", "digest": "a", "adapter_cost": "reboot"}]"#;
    const GRANTS: &str = r#""grants": [{"principal": {"variant": "account", "name": "alice"}, "resource_name": "kvm", "kind_name": "kvm", "actions": ["use"], "condition_description": null, "role_name": null, "mechanisms": ["device_group"]}]"#;
    const HOMES: &str = r#""homes": {"alice": [{"path": "/home/alice/.local/state/cymenixos/profile", "kind": "link", "target": "/nix/store/a-programs"}, {"path": "/home/alice/.local/state/cymenixos/environment", "kind": "file", "source": "/nix/store/a-environment", "mode": "0644"}], "bob": []}"#;

    fn try_decode_manifest(text: &str) -> Result<Manifest, String> {
        let document: ManifestDocument =
            serde_json::from_str(text).map_err(|error| error.to_string())?;
        Manifest::try_from(document).map_err(|error| error.to_string())
    }

    #[test]
    fn a_manifest_records_its_instances_its_grants_and_its_homes() {
        let text = format!("{{{INSTANCES}, {GRANTS}, {HOMES}}}");

        let manifest = try_decode_manifest(&text);

        let principal_names = manifest.as_ref().map(|decoded| {
            decoded
                .grants()
                .iter()
                .map(|grant| grant.principal().name().to_owned())
                .collect::<Vec<String>>()
        });
        let home_paths = manifest.as_ref().map(|decoded| {
            decoded
                .homes()
                .iter()
                .map(|home| {
                    let account_name = home.account_name();
                    let paths: Vec<&str> = home.entries().iter().map(Entry::path).collect();
                    let path_list = paths.join(", ");
                    format!("{account_name}: {path_list}")
                })
                .collect::<Vec<String>>()
        });
        assert_eq!(principal_names, Ok(vec!["alice".to_owned()]));
        assert_eq!(
            home_paths,
            Ok(vec![
                "alice: /home/alice/.local/state/cymenixos/profile, \
                 /home/alice/.local/state/cymenixos/environment"
                    .to_owned(),
                "bob: ".to_owned(),
            ])
        );
    }

    #[test]
    fn a_manifest_without_grants_is_an_error() {
        let text = format!("{{{INSTANCES}, {HOMES}}}");

        let manifest = try_decode_manifest(&text);

        assert!(manifest.is_err());
    }

    #[test]
    fn a_manifest_without_homes_is_an_error() {
        let text = format!("{{{INSTANCES}, {GRANTS}}}");

        let manifest = try_decode_manifest(&text);

        assert!(manifest.is_err());
    }

    #[test]
    fn a_home_whose_file_has_no_octal_mode_is_an_error() {
        let home = r#""homes": {"alice": [{"path": "/home/alice/.profile", "kind": "file", "source": "/nix/store/a-profile", "mode": "rw-r--r--"}]}"#;
        let text = format!("{{{INSTANCES}, {GRANTS}, {home}}}");

        let manifest = try_decode_manifest(&text);

        assert!(manifest.is_err());
    }
}
