use domain_driven_design_core::factory::Factory;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;

use crate::Error;
use crate::comparison::Comparison;
use crate::layout::parts::LayoutParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ComparisonFactory;

impl Layer for ComparisonFactory {
    type Layer = DomainLayer;
}

impl Factory<Comparison> for ComparisonFactory {
    type Blueprint<'blueprint> = LayoutParts<'blueprint>;
    type Error = Error;

    fn try_create_product(
        &self,
        blueprint: Self::Blueprint<'_>,
    ) -> Result<Comparison, Self::Error> {
        Comparison::try_from(blueprint)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture;
    use transition_core_storage_inventory::inventory::Inventory;
    use transition_core_storage_partition::kind::Kind;

    #[test]
    fn the_factory_creates_the_comparison_its_blueprint_yields()
    -> Result<(), transition_core_storage_disk::Error> {
        let disk = fixture::disk_factory(fixture::GIBIBYTE, 512)?;
        let scheme = fixture::unbounded_scheme();
        let partition = fixture::creation_factory("root", Kind::Data, fixture::whole());
        let partitions = vec![partition];
        let table = fixture::table_factory(scheme, partitions);
        let inventory = Inventory::Absence;
        let blueprint = LayoutParts {
            table: &table,
            disk,
            inventory: &inventory,
        };
        let factory = ComparisonFactory;

        let product = factory.try_create_product(blueprint);

        let expectation = Comparison::try_from(blueprint);
        assert_eq!(product, expectation);
        Ok(())
    }
}
