pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::pool_name::PoolName;
use crate::tool::Tool;
use parts::DiskCodeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskCode {
    tool: Tool,
    pool: PoolName,
    partition: Option<LayerName>,
}

impl Layer for DiskCode {
    type Layer = DomainLayer;
}

impl ValueObject for DiskCode {}

impl From<DiskCodeParts> for DiskCode {
    fn from(parts: DiskCodeParts) -> Self {
        let DiskCodeParts {
            tool,
            pool,
            partition,
        } = parts;
        Self {
            tool,
            pool,
            partition,
        }
    }
}

impl DiskCode {
    #[must_use]
    pub fn tool(&self) -> &Tool {
        &self.tool
    }

    #[must_use]
    pub fn pool(&self) -> &PoolName {
        &self.pool
    }

    #[must_use]
    pub fn maybe_partition(&self) -> Option<&LayerName> {
        self.partition.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_code_of_a_disk_names_its_tool_its_pool_and_the_partition_it_fills() {
        let parts = DiskCodeParts {
            tool: Tool::from("/nix/store/a-grub-bios/bin/grub-bios"),
            pool: PoolName::from("system"),
            partition: Some(LayerName::from("bios_boot")),
        };

        let disk_code = DiskCode::from(parts);

        assert_eq!(disk_code.pool(), &PoolName::from("system"));
        assert_eq!(
            disk_code.maybe_partition(),
            Some(&LayerName::from("bios_boot"))
        );
    }
}
