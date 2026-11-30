mod error;

use rustix::thread::CapabilitySets;
use wrapper_application::port::capability_controller;
use wrapper_core_handoff::capability_set::CapabilitySet;

pub use error::Error;

const CAPABILITY_POSITION_LIMIT: u32 = u64::BITS;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct CapabilityController;

impl From<()> for CapabilityController {
    fn from((): ()) -> Self {
        Self
    }
}

fn try_read_sets() -> Result<CapabilitySets, Error> {
    rustix::thread::capabilities(None).map_err(|source| Error {
        description: format!("the capabilities of the process cannot be read: {source}"),
    })
}

impl capability_controller::CapabilityController for CapabilityController {
    type Error = Error;

    fn try_read_permitted_capabilities(&self) -> Result<CapabilitySet, Self::Error> {
        let sets = try_read_sets()?;
        let bits = sets.permitted.bits();
        Ok(CapabilitySet::from(bits))
    }

    fn try_raise_capabilities(&self, capabilities: &CapabilitySet) -> Result<(), Self::Error> {
        let sets = try_read_sets()?;
        let raised = rustix::thread::CapabilitySet::from_bits_retain(capabilities.bits());
        let raised_sets = CapabilitySets {
            effective: sets.effective,
            permitted: sets.permitted,
            inheritable: sets.inheritable | raised,
        };
        rustix::thread::set_capabilities(None, raised_sets).map_err(|source| Error {
            description: format!(
                "the capabilities {:#x} cannot be raised into the inheritable set: {source}",
                capabilities.bits()
            ),
        })?;
        for position in 0..CAPABILITY_POSITION_LIMIT {
            let bit = 1u64 << position;
            if capabilities.bits() & bit == 0 {
                continue;
            }
            let capability = rustix::thread::CapabilitySet::from_bits_retain(bit);
            rustix::thread::configure_capability_in_ambient_set(capability, true).map_err(
                |source| Error {
                    description: format!(
                        "the capability {position} cannot be raised into the ambient set: {source}"
                    ),
                },
            )?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use capability_controller::CapabilityController as _;

    #[test]
    fn the_permitted_capabilities_of_the_process_are_read_and_raised_again() {
        let controller = CapabilityController;

        let permitted = controller.try_read_permitted_capabilities();
        let raise = permitted.map(|capabilities| controller.try_raise_capabilities(&capabilities));

        assert!(matches!(raise, Ok(Ok(()))));
    }

    #[test]
    fn raising_no_capability_changes_nothing() {
        let controller = CapabilityController;
        let empty_set = CapabilitySet::from(0);
        let before = try_read_sets();

        let raise = controller.try_raise_capabilities(&empty_set);

        let after = try_read_sets();
        assert_eq!(raise, Ok(()));
        assert_eq!(after, before);
    }
}
