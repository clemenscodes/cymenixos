use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::key_source::KeySource;
use crate::overhead::Overhead;
use crate::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct UnlockingParts {
    pub tools: Tools,
    pub key_source: Option<KeySource>,
    pub overhead: Overhead,
}

impl Layer for UnlockingParts {
    type Layer = DomainLayer;
}

impl ValueObject for UnlockingParts {}
