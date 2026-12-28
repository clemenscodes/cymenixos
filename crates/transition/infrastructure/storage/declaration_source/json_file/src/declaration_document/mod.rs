mod boot_code;
mod disk;
mod file_system;
mod pool;
mod root_layer;
mod tools;
mod unlocking;

use serde::Deserialize;
use transition_application::storage::declaration::Declaration;
use transition_application::storage::declaration::boot_code::BootCode;
use transition_application::storage::declaration::disk_declaration::DiskDeclaration;
use transition_application::storage::declaration::parts::DeclarationParts;
use transition_application::storage::declaration::pool::Pool;
use transition_application::storage::declaration::pool_name::PoolName;
use transition_application::storage::declaration::root_layer::RootLayer;
use transition_application::storage::declaration::unlocking::Unlocking;

use crate::Error;
use boot_code::BootCodeDocument;
use disk::DiskDocument;
use pool::PoolDocument;
use root_layer::RootLayerDocument;
use unlocking::UnlockingDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DeclarationDocument {
    root_pool: String,
    disks: Vec<DiskDocument>,
    pools: Vec<PoolDocument>,
    unlocking: Option<UnlockingDocument>,
    root_layers: Vec<RootLayerDocument>,
    boot_code: BootCodeDocument,
}

impl TryFrom<DeclarationDocument> for Declaration {
    type Error = Error;

    fn try_from(document: DeclarationDocument) -> Result<Self, Self::Error> {
        let DeclarationDocument {
            root_pool,
            disks: disk_documents,
            pools: pool_documents,
            unlocking: unlocking_document,
            root_layers: root_layer_documents,
            boot_code: boot_code_document,
        } = document;
        let disks = disk_documents
            .into_iter()
            .map(DiskDeclaration::from)
            .collect();
        let pools = pool_documents
            .into_iter()
            .map(Pool::try_from)
            .collect::<Result<Vec<Pool>, Error>>()?;
        let unlocking = unlocking_document.map(Unlocking::from);
        let root_layers = root_layer_documents
            .into_iter()
            .map(RootLayer::from)
            .collect();
        let parts = DeclarationParts {
            disks,
            pools,
            unlocking,
            root_layers,
            boot_code: BootCode::from(boot_code_document),
            root_pool: PoolName::from(root_pool),
        };
        Ok(Self::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::storage::declaration::file_system::FileSystem;
    use transition_application::storage::declaration::replication::Replication;
    use transition_application::storage::declaration::role::Role;

    const DECLARATION_TEXT: &str = r#"{
      "root_pool": "system",
      "disks": [{"role": "target", "serial": "cymenixos-target", "namespace": null}],
      "pools": [{
        "name": "system",
        "roles": ["target"],
        "tables": [{"role": "target", "table": {"table": "gpt", "identifier": "A", "partitions": [
          {"name": "efi_system", "identifier": "B", "type": "C12A7328-F81F-11D2-BA4B-00A0C93EC93B", "size": "100M", "preservation": "creation"},
          {"name": "vault", "identifier": "C", "type": "0FC63DAF-8483-4772-8E79-3D69D8477DE4", "size": "100%", "preservation": "creation"}
        ]}}],
        "partitions": [
          {"name": "efi_system", "index": 1, "openings": [], "subpool": null,
           "file_system": {"tools": {"probe": "/nix/store/a-vfat-probe/bin/vfat-probe"}, "mount_points": ["/boot"], "replication": "every"},
           "shrinkage": null},
          {"name": "vault", "index": 2,
           "openings": [{"mapper_name": "system-vault", "device": "/dev/mapper/system-vault"}],
           "subpool": {"tools": {"creation": "/nix/store/a-lvm-creation/bin/lvm-creation"}, "volumes": [
             {"name": "state", "device": "/dev/mapper/vault-state", "file_system": null}
           ]},
           "file_system": null,
           "shrinkage": "/nix/store/a-ext4-shrinkage/bin/ext4-shrinkage"}
        ]
      }],
      "unlocking": {"tools": {}, "key_source": "/var/lib/unlocking/key", "overhead": 33554432},
      "root_layers": [{"name": "swap", "tools": {"probe": null}}],
      "boot_code": {"disk": null, "efi_system": {"tree": "/nix/store/a-grub-efi-system-tree", "pool": "system", "partition": "efi_system"}, "boot_tree": null, "boot_mount_point": "/"}
    }"#;

    #[test]
    fn a_declaration_decodes_into_its_pools_layers_and_boot_code()
    -> Result<(), Box<dyn core::error::Error>> {
        let document: DeclarationDocument = serde_json::from_str(DECLARATION_TEXT)?;

        let declaration = Declaration::try_from(document)?;

        let pool = declaration.maybe_root_pool();
        let partitions = pool.map(Pool::partitions).unwrap_or_default();
        let replications: Vec<Option<Replication>> = partitions
            .iter()
            .map(|partition| {
                partition
                    .container()
                    .maybe_file_system()
                    .map(FileSystem::replication)
            })
            .collect();
        let mapper_names: Vec<Option<String>> = partitions
            .iter()
            .map(|partition| {
                partition
                    .container()
                    .openings()
                    .first()
                    .map(|opening| opening.mapper_name().to_string())
            })
            .collect();
        let volume_count = partitions
            .iter()
            .filter_map(|partition| partition.container().maybe_subpool())
            .map(|subpool| subpool.volumes().len())
            .sum::<usize>();
        let overhead = declaration
            .maybe_unlocking()
            .map(|unlocking| unlocking.overhead().byte_count());
        let role = Role::from("target");
        let serial = declaration
            .maybe_disk(&role)
            .map(|disk| disk.serial().to_string());
        assert_eq!(serial, Some("cymenixos-target".to_owned()));
        assert_eq!(replications, vec![Some(Replication::Every), None]);
        assert_eq!(mapper_names, vec![None, Some("system-vault".to_owned())]);
        assert_eq!(volume_count, 1);
        assert_eq!(overhead, Some(32 * 1024 * 1024));
        assert_eq!(declaration.boot_code().boot_mount_point().text(), "/");
        let system_partition = declaration
            .boot_code()
            .maybe_efi_system()
            .map(|system_code| system_code.partition().text());
        assert_eq!(system_partition, Some("efi_system"));
        Ok(())
    }

    #[test]
    fn a_declaration_without_unlocking_has_none() -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"root_pool": "system", "disks": [], "pools": [], "unlocking": null, "root_layers": [], "boot_code": {"disk": null, "efi_system": null, "boot_tree": null, "boot_mount_point": "/boot"}}"#;
        let document: DeclarationDocument = serde_json::from_str(text)?;

        let declaration = Declaration::try_from(document)?;

        assert_eq!(declaration.maybe_unlocking(), None);
        assert_eq!(declaration.root_pool().text(), "system");
        Ok(())
    }

    #[test]
    fn an_unknown_field_of_the_declaration_is_an_error() {
        let text = r#"{"root_pool": "system", "disks": [], "pools": [], "unlocking": null, "root_layers": [], "boot_code": {"disk": null, "efi_system": null, "boot_tree": null, "boot_mount_point": "/"}, "swap": true}"#;

        let document: Result<DeclarationDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
