pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::pool_name::PoolName;
use crate::tree_path::TreePath;
use parts::SystemCodeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SystemCode {
    tree: TreePath,
    pool: PoolName,
    partition: LayerName,
}

impl Layer for SystemCode {
    type Layer = DomainLayer;
}

impl ValueObject for SystemCode {}

impl From<SystemCodeParts> for SystemCode {
    fn from(parts: SystemCodeParts) -> Self {
        let SystemCodeParts {
            tree,
            pool,
            partition,
        } = parts;
        Self {
            tree,
            pool,
            partition,
        }
    }
}

impl SystemCode {
    #[must_use]
    pub fn tree(&self) -> &TreePath {
        &self.tree
    }

    #[must_use]
    pub fn pool(&self) -> &PoolName {
        &self.pool
    }

    #[must_use]
    pub fn partition(&self) -> &LayerName {
        &self.partition
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_code_of_an_efi_system_partition_names_its_tree_its_pool_and_its_partition() {
        let parts = SystemCodeParts {
            tree: TreePath::from("/nix/store/a-grub-efi-system-tree"),
            pool: PoolName::from("system"),
            partition: LayerName::from("efi"),
        };

        let system_code = SystemCode::from(parts);

        assert_eq!(system_code.pool(), &PoolName::from("system"));
        assert_eq!(system_code.partition(), &LayerName::from("efi"));
    }
}
