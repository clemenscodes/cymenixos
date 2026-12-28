pub mod boot_code;
pub mod container;
pub mod device_path;
pub mod disk_declaration;
pub mod enrollment;
pub mod file_system;
pub mod key_source;
pub mod layer_name;
pub mod mapper_name;
pub mod mount_point;
pub mod namespace;
pub mod opening;
pub mod overhead;
pub mod partition_index;
pub mod partition_layer;
pub mod parts;
pub mod pool;
pub mod pool_name;
pub mod replication;
pub mod role;
pub mod role_table;
pub mod root_layer;
pub mod serial;
pub mod subpool;
pub mod tool;
pub mod tools;
pub mod tree_path;
pub mod unlocking;
pub mod volume;

use crate::storage::declaration::boot_code::BootCode;
use crate::storage::declaration::disk_declaration::DiskDeclaration;
use crate::storage::declaration::pool::Pool;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::role::Role;
use crate::storage::declaration::root_layer::RootLayer;
use crate::storage::declaration::unlocking::Unlocking;
use parts::DeclarationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Declaration {
    disks: Vec<DiskDeclaration>,
    pools: Vec<Pool>,
    unlocking: Option<Unlocking>,
    root_layers: Vec<RootLayer>,
    boot_code: BootCode,
    root_pool: PoolName,
}

impl From<DeclarationParts> for Declaration {
    fn from(parts: DeclarationParts) -> Self {
        let DeclarationParts {
            disks,
            pools,
            unlocking,
            root_layers,
            boot_code,
            root_pool,
        } = parts;
        Self {
            disks,
            pools,
            unlocking,
            root_layers,
            boot_code,
            root_pool,
        }
    }
}

impl Declaration {
    #[must_use]
    pub fn disks(&self) -> &[DiskDeclaration] {
        &self.disks
    }

    #[must_use]
    pub fn pools(&self) -> &[Pool] {
        &self.pools
    }

    #[must_use]
    pub fn maybe_unlocking(&self) -> Option<&Unlocking> {
        self.unlocking.as_ref()
    }

    #[must_use]
    pub fn root_layers(&self) -> &[RootLayer] {
        &self.root_layers
    }

    #[must_use]
    pub fn boot_code(&self) -> &BootCode {
        &self.boot_code
    }

    #[must_use]
    pub fn root_pool(&self) -> &PoolName {
        &self.root_pool
    }
}

impl Declaration {
    #[must_use]
    pub fn maybe_pool(&self, name: &PoolName) -> Option<&Pool> {
        self.pools.iter().find(|pool| pool.name() == name)
    }

    #[must_use]
    pub fn maybe_disk(&self, role: &Role) -> Option<&DiskDeclaration> {
        self.disks.iter().find(|disk| disk.role() == role)
    }

    #[must_use]
    pub fn maybe_root_pool(&self) -> Option<&Pool> {
        self.maybe_pool(&self.root_pool)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::declaration::boot_code::parts::BootCodeParts;
    use crate::storage::declaration::disk_declaration::parts::DiskDeclarationParts;
    use crate::storage::declaration::mount_point::MountPoint;
    use crate::storage::declaration::pool::parts::PoolParts;
    use crate::storage::declaration::serial::Serial;

    fn declaration_factory() -> Declaration {
        let disk_parts = DiskDeclarationParts {
            role: Role::from("target"),
            serial: Serial::from("S6B0NL0W000001"),
            namespace: None,
        };
        let pool_parts = PoolParts {
            name: PoolName::from("system"),
            roles: vec![Role::from("target")],
            tables: Vec::new(),
            partitions: Vec::new(),
        };
        let boot_code_parts = BootCodeParts {
            disk: None,
            efi_system: None,
            boot_tree: None,
            boot_mount_point: MountPoint::from("/"),
        };
        let parts = DeclarationParts {
            disks: vec![DiskDeclaration::from(disk_parts)],
            pools: vec![Pool::from(pool_parts)],
            unlocking: None,
            root_layers: Vec::new(),
            boot_code: BootCode::from(boot_code_parts),
            root_pool: PoolName::from("system"),
        };
        Declaration::from(parts)
    }

    #[test]
    fn a_declaration_finds_its_pools_and_its_disks_by_their_names() {
        let declaration = declaration_factory();

        let pool = declaration.maybe_pool(&PoolName::from("system"));
        let disk = declaration.maybe_disk(&Role::from("target"));
        let stranger = declaration.maybe_pool(&PoolName::from("spare"));

        assert_eq!(pool.map(Pool::name), Some(&PoolName::from("system")));
        assert_eq!(
            disk.map(DiskDeclaration::serial),
            Some(&Serial::from("S6B0NL0W000001"))
        );
        assert_eq!(stranger, None);
    }

    #[test]
    fn the_root_pool_is_the_pool_the_declaration_names_for_the_root() {
        let declaration = declaration_factory();

        let root_pool = declaration.maybe_root_pool();

        assert_eq!(root_pool.map(Pool::name), Some(&PoolName::from("system")));
    }
}
