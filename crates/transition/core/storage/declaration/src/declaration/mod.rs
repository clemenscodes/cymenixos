pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::boot_code::BootCode;
use crate::disk_declaration::DiskDeclaration;
use crate::pool::Pool;
use crate::pool_name::PoolName;
use crate::role::Role;
use crate::root_layer::RootLayer;
use crate::unlocking::Unlocking;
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

impl Layer for Declaration {
    type Layer = DomainLayer;
}

impl ValueObject for Declaration {}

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
    use crate::boot_code::parts::BootCodeParts;
    use crate::disk_declaration::parts::DiskDeclarationParts;
    use crate::mount_point::MountPoint;
    use crate::pool::parts::PoolParts;
    use crate::serial::Serial;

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
