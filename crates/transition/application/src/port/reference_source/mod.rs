use transition_core_reference::reference::Reference;

pub trait ReferenceSource {
    type Error: core::error::Error;

    fn try_read_reference(&self, path: &str) -> Result<Reference, Self::Error>;
}
