mod container;

use serde::Deserialize;
use transition_application::storage::declaration::container::Container;
use transition_application::storage::declaration::layer_name::LayerName;
use transition_application::storage::declaration::partition_index::PartitionIndex;
use transition_application::storage::declaration::partition_layer::PartitionLayer;
use transition_application::storage::declaration::partition_layer::parts::PartitionLayerParts;

use crate::declaration_document::file_system::FileSystemDocument;
use container::ContainerDocument;
use container::opening::OpeningDocument;
use container::subpool::SubpoolDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartitionLayerDocument {
    name: String,
    index: u64,
    #[serde(default)]
    openings: Vec<OpeningDocument>,
    subpool: Option<SubpoolDocument>,
    file_system: Option<FileSystemDocument>,
    shrinkage: Option<String>,
}

impl From<PartitionLayerDocument> for PartitionLayer {
    fn from(document: PartitionLayerDocument) -> Self {
        let PartitionLayerDocument {
            name,
            index,
            openings,
            subpool,
            file_system,
            shrinkage,
        } = document;
        let container_document = ContainerDocument {
            openings,
            subpool,
            file_system,
            shrinkage,
        };
        let parts = PartitionLayerParts {
            name: LayerName::from(name),
            index: PartitionIndex::from(index),
            container: Container::from(container_document),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::declaration::device_path::DevicePath;
    use transition_application::storage::declaration::file_system::FileSystem;
    use transition_application::storage::declaration::mapper_name::MapperName;
    use transition_application::storage::declaration::opening::Opening;
    use transition_application::storage::declaration::opening::parts::OpeningParts;
    use transition_application::storage::declaration::subpool::Subpool;
    use transition_application::storage::declaration::volume::Volume;

    const NESTED_PARTITION_TEXT: &str = r#"{
      "name": "disk", "index": 2, "openings": [], "file_system": null, "shrinkage": null,
      "subpool": {"tools": {"creation": "lvm-creation"}, "volumes": [
        {"name": "boot", "device": "/dev/mapper/system-boot", "tools": {}, "openings": [],
         "subpool": null, "shrinkage": null,
         "file_system": {"tools": {}, "mount_points": ["/boot"], "replication": "first"}},
        {"name": "vault", "device": "/dev/mapper/system-vault", "tools": {},
         "openings": [{"mapper_name": "system-disk-vault", "device": "/dev/mapper/system-disk-vault"}],
         "file_system": null, "shrinkage": null,
         "subpool": {"tools": {"creation": "zfs-creation"}, "volumes": [
           {"name": "root", "device": "vault/root", "tools": {}, "openings": [], "subpool": null, "shrinkage": null,
            "file_system": {"tools": {}, "mount_points": ["/"], "replication": "first"}},
           {"name": "nix", "device": "vault/nix", "tools": {}, "openings": [], "subpool": null, "shrinkage": null,
            "file_system": {"tools": {}, "mount_points": ["/nix"], "replication": "first"}},
           {"name": "persist", "device": "vault/persist", "tools": {}, "openings": [], "subpool": null, "shrinkage": null,
            "file_system": {"tools": {}, "mount_points": ["/persist"], "replication": "first"}}
         ]}}
      ]}
    }"#;

    fn volume_names(subpool: &Subpool) -> Vec<String> {
        subpool
            .volumes()
            .iter()
            .map(|volume| volume.name().to_string())
            .collect()
    }

    fn mount_points(subpool: &Subpool) -> Vec<String> {
        subpool
            .volumes()
            .iter()
            .filter_map(|volume| volume.container().maybe_file_system())
            .flat_map(FileSystem::mount_points)
            .map(|mount_point| mount_point.text().to_owned())
            .collect()
    }

    #[test]
    fn a_nested_partition_decodes_into_its_volumes_and_their_nested_subpool()
    -> Result<(), serde_json::Error> {
        let document: PartitionLayerDocument = serde_json::from_str(NESTED_PARTITION_TEXT)?;
        let opening_parts = OpeningParts {
            mapper_name: MapperName::from("system-disk-vault"),
            device: DevicePath::from("/dev/mapper/system-disk-vault"),
        };
        let expected_opening = Opening::from(opening_parts);

        let partition = PartitionLayer::from(document);

        let outer_subpool = partition.container().maybe_subpool();
        let outer_names = outer_subpool.map(volume_names).unwrap_or_default();
        let vault = outer_subpool
            .and_then(|subpool| subpool.volumes().get(1))
            .map(Volume::container);
        let vault_openings: Vec<Opening> = vault
            .map(|container| container.openings().to_vec())
            .unwrap_or_default();
        let inner_subpool = vault.and_then(Container::maybe_subpool);
        let inner_names = inner_subpool.map(volume_names).unwrap_or_default();
        let inner_mount_points = inner_subpool.map(mount_points).unwrap_or_default();
        assert_eq!(outer_names, vec!["boot", "vault"]);
        assert_eq!(vault_openings, vec![expected_opening]);
        assert_eq!(inner_names, vec!["root", "nix", "persist"]);
        assert_eq!(inner_mount_points, vec!["/", "/nix", "/persist"]);
        let vault_file_system = vault.and_then(Container::maybe_file_system);
        assert_eq!(vault_file_system, None);
        Ok(())
    }
}
