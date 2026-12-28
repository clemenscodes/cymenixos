use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::disk::Disk;
use transition_core_storage_table::scheme::Scheme;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct AreaParts<'scheme> {
    pub scheme: &'scheme Scheme,
    pub disk: Disk,
}

impl Layer for AreaParts<'_> {
    type Layer = DomainLayer;
}

impl ValueObject for AreaParts<'_> {}
