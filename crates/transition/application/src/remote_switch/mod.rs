pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use parts::RemoteSwitchParts;

pub struct RemoteSwitch<C: Composition> {
    remote_host: C::RemoteHost,
}

impl<C: Composition> From<RemoteSwitchParts<C>> for RemoteSwitch<C> {
    fn from(parts: RemoteSwitchParts<C>) -> Self {
        let RemoteSwitchParts { remote_host } = parts;
        Self { remote_host }
    }
}

fn switch_error(phase: &str, description: &impl ToString) -> Error {
    Error::RemoteHost {
        phase: phase.to_owned(),
        description: description.to_string(),
    }
}

impl<C: Composition> RemoteSwitch<C> {
    pub fn try_switch(&self, address: &RemoteAddress, generation: &str) -> Result<(), Error> {
        self.remote_host
            .try_send_generation(address, generation)
            .map_err(|error| switch_error("generation", &error))?;
        self.remote_host
            .try_switch(address, generation)
            .map_err(|error| switch_error("switch", &error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::remote_host::RemoteHostFixture;

    const GENERATION: &str = "/nix/store/a-generation";

    fn address_factory() -> RemoteAddress {
        RemoteAddress {
            host: "oro".to_owned(),
            port: 22,
        }
    }

    fn switch_factory(remote_host: RemoteHostFixture) -> RemoteSwitch<CompositionFixture> {
        RemoteSwitch::from(RemoteSwitchParts { remote_host })
    }

    #[test]
    fn a_remote_switch_sends_the_generation_before_it_switches_the_host_to_it() {
        let remote_switch = switch_factory(RemoteHostFixture::default());

        let outcome = remote_switch.try_switch(&address_factory(), GENERATION);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            remote_switch.remote_host.requests(),
            vec![
                format!("generation {GENERATION} to oro:22"),
                format!("switch oro:22 to {GENERATION}"),
            ]
        );
    }

    #[test]
    fn a_generation_the_host_does_not_receive_switches_nothing() {
        let remote_host = RemoteHostFixture::default();
        remote_host.fail_in_phase("generation");
        let remote_switch = switch_factory(remote_host);

        let outcome = remote_switch.try_switch(&address_factory(), GENERATION);

        assert_eq!(
            outcome,
            Err(Error::RemoteHost {
                phase: "generation".to_owned(),
                description: "generation refused".to_owned(),
            })
        );
        assert_eq!(
            remote_switch.remote_host.requests(),
            vec![format!("generation {GENERATION} to oro:22")]
        );
    }
}
