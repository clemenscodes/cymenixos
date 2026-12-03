use std::env;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use transition_application::Error;
use transition_application::home_placement::HomePlacement;
use transition_application::home_placement::parts::HomePlacementParts;
use transition_application::home_transition::HomeTransition;
use transition_application::home_transition::parts::HomeTransitionParts;
use transition_application::rights::Rights;
use transition_application::rights::parts::RightsParts;
use transition_application::transition::Transition;
use transition_application::transition::parts::TransitionParts;
use transition_core_permission::grant::Grant;

use crate::arguments::Arguments;
use crate::arguments::request::Request;
use crate::arguments::request::home_request::HomeRequest;
use crate::composition::Composition;

pub struct Program {
    request: Request,
    transition: Transition<Composition>,
    rights: Rights<Composition>,
    home_placement: HomePlacement<Composition>,
    home_transition: HomeTransition<Composition>,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let request = arguments.request().clone();
        let parts = TransitionParts {
            file_system: ().into(),
            record_reader: ().into(),
            state_store: ().into(),
            account_database: ().into(),
            profile_store: ().into(),
            plan_runner: ().into(),
        };
        let transition = Transition::from(parts);
        let rights_parts = RightsParts {
            record_reader: ().into(),
            state_store: ().into(),
        };
        let rights = Rights::from(rights_parts);
        let home_placement_parts = HomePlacementParts {
            file_system: ().into(),
            record_reader: ().into(),
        };
        let home_placement = HomePlacement::from(home_placement_parts);
        let home_transition_parts = HomeTransitionParts {
            file_system: ().into(),
            package_store: ().into(),
            plan_runner: ().into(),
        };
        let home_transition = HomeTransition::from(home_transition_parts);
        Self {
            request,
            transition,
            rights,
            home_placement,
            home_transition,
        }
    }
}

const STATE_PATH: &str = ".local/state/cymenixos";

const BOOT_REQUIREMENT_STATUS: u8 = 3;

fn failure_code(error: &Error) -> ExitCode {
    match error {
        Error::CostExcess { .. } => ExitCode::from(BOOT_REQUIREMENT_STATUS),
        Error::Record { .. }
        | Error::FileSystem { .. }
        | Error::State { .. }
        | Error::AccountDatabase { .. }
        | Error::Profile { .. }
        | Error::Plan { .. }
        | Error::IdentifierAbsence { .. }
        | Error::PreviousGenerationAbsence
        | Error::PreviousHomeAbsence
        | Error::HomeAbsence { .. }
        | Error::PackageStore { .. }
        | Error::CurrentGenerationAbsence
        | Error::DefaultFlavorAbsence { .. }
        | Error::FlavorGenerationForm { .. } => ExitCode::FAILURE,
    }
}

fn try_resolve_store_path(path: &str) -> Result<String, Error> {
    let store_path = fs::canonicalize(path).map_err(|source| Error::FileSystem {
        path: path.to_owned(),
        description: source.to_string(),
    })?;
    let store_path_text = store_path.display().to_string();
    Ok(store_path_text)
}

fn try_read_state_directory() -> Result<String, Error> {
    let home = env::var("HOME").map_err(|source| Error::FileSystem {
        path: "HOME".to_owned(),
        description: source.to_string(),
    })?;
    let state_directory = format!("{home}/{STATE_PATH}");
    Ok(state_directory)
}

fn try_resolve_generation(entry: &str) -> Result<String, Error> {
    let entry_path = Path::new(entry);
    let metadata = fs::metadata(entry_path).map_err(|source| Error::FileSystem {
        path: entry.to_owned(),
        description: source.to_string(),
    })?;
    let generation_path = if metadata.is_dir() {
        entry_path
    } else {
        entry_path.parent().unwrap_or(entry_path)
    };
    let generation = generation_path.display().to_string();
    Ok(generation)
}

impl Program {
    pub fn exit_code(&self) -> ExitCode {
        let outcome: Result<Vec<String>, Error> = match &self.request {
            Request::Activate { entry } => try_resolve_generation(entry).and_then(|generation| {
                self.transition
                    .try_activate(&generation)
                    .map(|()| vec![format!("activated {generation}")])
            }),
            Request::Boot { generation } => {
                try_resolve_store_path(generation).and_then(|store_generation| {
                    self.transition
                        .try_boot(&store_generation)
                        .map(|()| vec![format!("next boot {store_generation}")])
                })
            }
            Request::Switch { generation } => {
                try_resolve_store_path(generation).and_then(|store_generation| {
                    self.transition
                        .try_switch(&store_generation)
                        .map(|_cost| vec![format!("switched to {store_generation}")])
                })
            }
            Request::RollBack => self
                .transition
                .try_roll_back()
                .map(|_cost| vec!["rolled back".to_owned()]),
            Request::Place {
                home_generation,
                state_directory,
            } => self
                .home_placement
                .try_place_home(home_generation, state_directory)
                .map(|()| vec![format!("home placed {home_generation}")]),
            Request::Home { request } => self.try_transition_home(request),
            Request::Rights { account, resource } => {
                let account_name = account.as_deref();
                let resource_name = resource.as_deref();
                self.try_list_rights(account_name, resource_name)
            }
        };
        match outcome {
            Ok(lines) => {
                for line in lines {
                    println!("cymenixos: {line}");
                }
                ExitCode::SUCCESS
            }
            Err(error) => {
                eprintln!("error: cymenixos: {error}");
                failure_code(&error)
            }
        }
    }
}

impl Program {
    fn try_transition_home(&self, request: &HomeRequest) -> Result<Vec<String>, Error> {
        let state_directory = try_read_state_directory()?;
        match request {
            HomeRequest::Activate { home_generation } => {
                let store_generation = try_resolve_store_path(home_generation)?;
                self.home_transition
                    .try_activate_home(&store_generation, &state_directory)
                    .map(|generation| vec![format!("home activated {generation}")])
            }
            HomeRequest::Switch { store_path } => self
                .home_transition
                .try_switch_home(store_path, &state_directory)
                .map(|generation| vec![format!("home switched to {generation}")]),
            HomeRequest::RollBack => self
                .home_transition
                .try_roll_back_home(&state_directory)
                .map(|generation| vec![format!("home rolled back to {generation}")]),
        }
    }

    fn try_list_rights(
        &self,
        account_name: Option<&str>,
        resource_name: Option<&str>,
    ) -> Result<Vec<String>, Error> {
        let mut lines = Vec::new();
        if let Some(name) = account_name {
            let grants = self.rights.try_list_account_grants(name)?;
            let subject = format!("account {name}");
            let section = compose_rights_section(&subject, &grants);
            lines.extend(section);
        }
        if let Some(name) = resource_name {
            let grants = self.rights.try_list_resource_grants(name)?;
            let subject = format!("resource {name}");
            let section = compose_rights_section(&subject, &grants);
            lines.extend(section);
        }
        Ok(lines)
    }
}

fn compose_rights_section(subject: &str, grants: &[Grant]) -> Vec<String> {
    if grants.is_empty() {
        return vec![format!("{subject}: no grants")];
    }
    grants.iter().map(Grant::to_string).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_permission::grant::parts::GrantParts;
    use transition_core_permission::principal::Principal;

    #[test]
    fn a_section_of_rights_names_every_grant_on_a_line() {
        let parts = GrantParts {
            principal: Principal::Account {
                name: "alice".to_owned(),
            },
            resource_name: "kvm".to_owned(),
            kind_name: "kvm".to_owned(),
            action_names: vec!["use".to_owned()],
            condition_description: None,
            role_name: None,
            mechanism_names: vec!["device_group".to_owned()],
        };
        let grants = vec![Grant::from(parts)];

        let section = compose_rights_section("resource kvm", &grants);

        assert_eq!(
            section,
            vec!["account alice: kvm.use, own grant, by device_group".to_owned()]
        );
    }

    #[test]
    fn a_section_without_grants_names_its_subject_without_grants() {
        let grants = Vec::new();

        let section = compose_rights_section("account bob", &grants);

        assert_eq!(section, vec!["account bob: no grants".to_owned()]);
    }
}
