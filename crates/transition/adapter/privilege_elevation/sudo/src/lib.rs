use core::fmt;
use std::process::Command;

use transition_application::port::privilege_elevation;
use transition_application::port::privilege_elevation::ElevatedTransition;
use transition_application::port::privilege_elevation::TransitionStatus;

const PROGRAM_NAME: &str = "sudo";
const TRANSITION_PROGRAM_NAME: &str = "cymenixos";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{PROGRAM_NAME}: {}", self.description)
    }
}

impl core::error::Error for Error {}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PrivilegeElevation;

impl From<()> for PrivilegeElevation {
    fn from((): ()) -> Self {
        Self
    }
}

fn compose_arguments(transition: &ElevatedTransition) -> Vec<String> {
    let ElevatedTransition { kind, generation } = transition;
    vec![
        TRANSITION_PROGRAM_NAME.to_owned(),
        kind.to_string(),
        generation.clone(),
    ]
}

impl privilege_elevation::PrivilegeElevation for PrivilegeElevation {
    type Error = Error;

    fn try_elevate_transition(
        &self,
        transition: &ElevatedTransition,
    ) -> Result<TransitionStatus, Self::Error> {
        let arguments = compose_arguments(transition);
        let status = Command::new(PROGRAM_NAME)
            .args(arguments)
            .status()
            .map_err(|source| Error {
                description: source.to_string(),
            })?;
        if status.success() {
            return Ok(TransitionStatus::Success);
        }
        let Some(code) = status.code() else {
            return Err(Error {
                description: status.to_string(),
            });
        };
        let refusal_status = u8::try_from(code).map_err(|source| Error {
            description: format!("{status}: {source}"),
        })?;
        Ok(TransitionStatus::Refusal {
            status: refusal_status,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::port::privilege_elevation::TransitionKind;

    #[test]
    fn an_elevation_hands_the_kind_and_the_generation_to_cymenixos() {
        let transition = ElevatedTransition {
            kind: TransitionKind::Boot,
            generation: "/nix/store/b-generation".to_owned(),
        };

        let arguments = compose_arguments(&transition);

        assert_eq!(
            arguments,
            vec![
                "cymenixos".to_owned(),
                "boot".to_owned(),
                "/nix/store/b-generation".to_owned(),
            ]
        );
    }
}
