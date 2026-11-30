use wrapper_core_handoff::capability_set::CapabilitySet;

pub trait CapabilityController {
    type Error: core::error::Error;

    fn try_read_permitted_capabilities(&self) -> Result<CapabilitySet, Self::Error>;

    fn try_raise_capabilities(&self, capabilities: &CapabilitySet) -> Result<(), Self::Error>;
}
