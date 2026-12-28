pub mod parts;

use core::convert::Infallible;

use wrapper_core_handoff::restoration::Restoration;
use wrapper_core_handoff::restoration::parts::RestorationParts;

use crate::Error;
use crate::call::Call;
use crate::composition::Composition;
use crate::invocation::Invocation;
use crate::invocation::parts::InvocationParts;
use crate::port::capability_controller::CapabilityController;
use crate::port::loader::Loader;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::session_source::SessionSource;
use crate::port::target_source::TargetSource;
use crate::session_variable::SessionVariable;
use parts::HandoffParts;

pub struct Handoff<C: Composition> {
    target_source: C::TargetSource,
    session_source: C::SessionSource,
    loader: C::Loader,
    capability_controller: C::CapabilityController,
    process_replacement: C::ProcessReplacement,
}

impl<C: Composition> From<HandoffParts<C>> for Handoff<C> {
    fn from(parts: HandoffParts<C>) -> Self {
        let HandoffParts {
            target_source,
            session_source,
            loader,
            capability_controller,
            process_replacement,
        } = parts;
        Self {
            target_source,
            session_source,
            loader,
            capability_controller,
            process_replacement,
        }
    }
}

fn capability_error(description: &impl core::fmt::Display) -> Error {
    Error::Capability {
        description: description.to_string(),
    }
}

impl<C: Composition> Handoff<C> {
    pub fn try_hand_off(&self, call: &Call) -> Result<Infallible, Error> {
        let program = self
            .target_source
            .try_read_target()
            .map_err(|error| Error::Target {
                description: error.to_string(),
            })?;
        let session_variables =
            self.session_source
                .try_read_session_variables()
                .map_err(|error| Error::Session {
                    description: error.to_string(),
                })?;
        let restoration_parts = RestorationParts {
            session_variables: session_variables.into_iter().map(Into::into).collect(),
            received_names: call.text_variable_names(),
            dropped_names: self.loader.dropped_variable_names(),
        };
        let restoration = Restoration::from(restoration_parts);
        let capabilities = self
            .capability_controller
            .try_read_permitted_capabilities()
            .map_err(|error| capability_error(&error))?;
        self.capability_controller
            .try_raise_capabilities(&capabilities)
            .map_err(|error| capability_error(&error))?;
        let invocation_parts = InvocationParts {
            program,
            arguments: call.arguments().to_vec(),
            variables: restoration
                .variables()
                .iter()
                .map(SessionVariable::from)
                .collect(),
        };
        let invocation = Invocation::from(invocation_parts);
        self.process_replacement
            .try_replace_process(&invocation)
            .map_err(|error| Error::Replacement {
                program: invocation.program().to_owned(),
                description: error.to_string(),
            })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::capability_set::CapabilitySet;
    use std::ffi::OsString;

    use crate::fixture;

    #[test]
    fn a_handoff_raises_every_permitted_capability_and_starts_the_target_with_the_dropped_variables()
     {
        let variables = vec![
            fixture::variable_factory("LD_LIBRARY_PATH", "/usr/lib/jack"),
            fixture::variable_factory("XDG_DATA_DIRS", "/usr/share"),
        ];
        let handoff =
            fixture::handoff_factory(Some("/nix/store/a-hyprland/bin/Hyprland"), Some(variables));
        let call = fixture::call_factory();

        let outcome = handoff.try_hand_off(&call);

        let expectation = Invocation::from(InvocationParts {
            program: "/nix/store/a-hyprland/bin/Hyprland".to_owned(),
            arguments: vec![OsString::from("Hyprland"), OsString::from("--verbose")],
            variables: vec![fixture::variable_factory(
                "LD_LIBRARY_PATH",
                "/usr/lib/jack",
            )],
        });
        let raised_capabilities = handoff.capability_controller.raised();
        let invocations = handoff.process_replacement.invocations();
        assert_eq!(
            outcome,
            Err(Error::Replacement {
                program: "/nix/store/a-hyprland/bin/Hyprland".to_owned(),
                description: "the fixture replaces no process".to_owned(),
            })
        );
        assert_eq!(raised_capabilities, vec![CapabilitySet::from(1 << 23)]);
        assert_eq!(invocations, vec![expectation]);
    }

    #[test]
    fn a_wrapper_without_a_target_raises_nothing_and_starts_nothing() {
        let handoff = fixture::handoff_factory(None, Some(Vec::new()));
        let call = fixture::call_factory();

        let outcome = handoff.try_hand_off(&call);

        let expectation = Err(Error::Target {
            description: "the trailer is absent".to_owned(),
        });
        let raised_capabilities = handoff.capability_controller.raised();
        let invocations = handoff.process_replacement.invocations();
        assert_eq!(outcome, expectation);
        assert_eq!(raised_capabilities, Vec::new());
        assert_eq!(invocations, Vec::new());
    }

    #[test]
    fn session_variables_that_cannot_be_read_raise_nothing_and_start_nothing() {
        let handoff = fixture::handoff_factory(Some("/nix/store/a-hyprland/bin/Hyprland"), None);
        let call = fixture::call_factory();

        let outcome = handoff.try_hand_off(&call);

        let expectation = Err(Error::Session {
            description: "/etc/environment is absent".to_owned(),
        });
        let raised_capabilities = handoff.capability_controller.raised();
        let invocations = handoff.process_replacement.invocations();
        assert_eq!(outcome, expectation);
        assert_eq!(raised_capabilities, Vec::new());
        assert_eq!(invocations, Vec::new());
    }
}
