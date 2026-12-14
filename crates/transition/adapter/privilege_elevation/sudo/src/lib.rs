use core::fmt;
use std::env;
use std::fs;
use std::os::unix::fs::MetadataExt as _;
use std::path::Path;
use std::process::Command;

use transition_application::port::privilege_elevation;
use transition_application::port::privilege_elevation::ElevatedSelection;
use transition_application::port::privilege_elevation::ElevatedTransition;
use transition_application::port::privilege_elevation::Privilege;
use transition_application::port::privilege_elevation::TransitionStatus;

const PROGRAM_NAME: &str = "sudo";
const ELEVATION_VARIABLE: &str = "ELEVATION_PROGRAM";
const TRANSITION_PROGRAM_NAME: &str = "cymenixos";
const GENERATION_PROGRAM_PATH: &str = "cymenixos/bin/cymenixos";
const PROCESS_PATH: &str = "/proc/self";
const ROOT_IDENTIFIER: u32 = 0;
const SELECTION_REQUEST: &str = "next";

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

fn generation_program(generation: &str) -> String {
    let program = Path::new(generation).join(GENERATION_PROGRAM_PATH);
    if program.exists() {
        return program.display().to_string();
    }
    TRANSITION_PROGRAM_NAME.to_owned()
}

fn compose_arguments(transition: &ElevatedTransition) -> Vec<String> {
    let ElevatedTransition { kind, generation } = transition;
    vec![
        generation_program(generation),
        kind.to_string(),
        generation.clone(),
    ]
}

fn try_compose_selection_arguments(selection: &ElevatedSelection) -> Result<Vec<String>, Error> {
    let ElevatedSelection { flavor, ordinal } = selection;
    let program = env::current_exe().map_err(|source| Error {
        description: format!("{TRANSITION_PROGRAM_NAME}: {source}"),
    })?;
    let mut arguments = vec![
        program.display().to_string(),
        SELECTION_REQUEST.to_owned(),
        flavor.clone(),
    ];
    if let Some(generation_ordinal) = ordinal {
        arguments.push(generation_ordinal.to_string());
    }
    Ok(arguments)
}

fn try_read_elevation_program() -> Result<String, Error> {
    env::var(ELEVATION_VARIABLE).map_err(|_| Error {
        description: format!(
            "the machine chooses no privilege elevation, so {TRANSITION_PROGRAM_NAME} runs this \
             request as root alone"
        ),
    })
}

fn try_run_elevated(arguments: Vec<String>) -> Result<TransitionStatus, Error> {
    let program = try_read_elevation_program()?;
    let status = Command::new(program)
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

impl privilege_elevation::PrivilegeElevation for PrivilegeElevation {
    type Error = Error;

    fn try_elevate_transition(
        &self,
        transition: &ElevatedTransition,
    ) -> Result<TransitionStatus, Self::Error> {
        let arguments = compose_arguments(transition);
        try_run_elevated(arguments)
    }

    fn try_elevate_selection(
        &self,
        selection: &ElevatedSelection,
    ) -> Result<TransitionStatus, Self::Error> {
        let arguments = try_compose_selection_arguments(selection)?;
        try_run_elevated(arguments)
    }

    fn try_read_privilege(&self) -> Result<Privilege, Self::Error> {
        let metadata = fs::metadata(PROCESS_PATH).map_err(|source| Error {
            description: format!("{PROCESS_PATH}: {source}"),
        })?;
        let identifier = metadata.uid();
        Ok(privilege(identifier))
    }
}

fn privilege(identifier: u32) -> Privilege {
    if identifier == ROOT_IDENTIFIER {
        return Privilege::Root;
    }
    Privilege::Account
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

    #[test]
    fn an_elevation_runs_the_program_of_the_generation_where_it_names_one() {
        let directory = std::env::temp_dir().join("cymenixos-elevation-test-generation");
        let program_directory = directory.join("cymenixos/bin");
        std::fs::create_dir_all(&program_directory).ok();
        std::fs::write(program_directory.join("cymenixos"), "").ok();
        let generation = directory.display().to_string();
        let transition = ElevatedTransition {
            kind: TransitionKind::Boot,
            generation: generation.clone(),
        };

        let arguments = compose_arguments(&transition);

        std::fs::remove_dir_all(&directory).ok();
        assert_eq!(
            arguments,
            vec![
                format!("{generation}/cymenixos/bin/cymenixos"),
                "boot".to_owned(),
                generation,
            ]
        );
    }

    #[test]
    fn the_identifier_0_is_root_and_every_other_identifier_an_account() {
        let root_identifier = 0;
        let account_identifier = 1000;

        let root_privilege = privilege(root_identifier);
        let account_privilege = privilege(account_identifier);

        assert_eq!(root_privilege, Privilege::Root);
        assert_eq!(account_privilege, Privilege::Account);
    }
}
