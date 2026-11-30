use std::fs;
use std::path::Path;
use std::process::ExitCode;

use transition_application::Error;
use transition_application::home_placement::HomePlacement;
use transition_application::home_placement::parts::HomePlacementParts;
use transition_application::rights::Rights;
use transition_application::rights::parts::RightsParts;
use transition_application::transition::Transition;
use transition_application::transition::parts::TransitionParts;
use transition_core_permission::grant::Grant;

use crate::arguments::Arguments;
use crate::arguments::request::Request;
use crate::composition::Composition;

pub struct Program {
    request: Request,
    transition: Transition<Composition>,
    rights: Rights<Composition>,
    home_placement: HomePlacement<Composition>,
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
        Self {
            request,
            transition,
            rights,
            home_placement,
        }
    }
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
        let outcome: Result<String, Error> = match &self.request {
            Request::Activate { entry } => try_resolve_generation(entry).and_then(|generation| {
                self.transition
                    .try_activate(&generation)
                    .map(|()| format!("activated {generation}"))
            }),
            Request::Boot { generation } => self
                .transition
                .try_boot(generation)
                .map(|()| format!("{generation} boots next")),
            Request::Switch { generation } => self
                .transition
                .try_switch(generation)
                .map(|cost| format!("switched to {generation}, which cost {cost}")),
            Request::RollBack => self
                .transition
                .try_roll_back()
                .map(|cost| format!("rolled back, which cost {cost}")),
            Request::Place {
                home_generation,
                state_directory,
            } => self
                .home_placement
                .try_place_home(home_generation, state_directory)
                .map(|()| format!("placed {home_generation}")),
            Request::Rights { account, resource } => {
                let account_name = account.as_deref();
                let resource_name = resource.as_deref();
                self.try_list_rights(account_name, resource_name)
            }
        };
        match outcome {
            Ok(report) => {
                println!("cymenixos: {report}");
                ExitCode::SUCCESS
            }
            Err(error) => {
                eprintln!("cymenixos: {error}");
                ExitCode::FAILURE
            }
        }
    }
}

impl Program {
    fn try_list_rights(
        &self,
        account_name: Option<&str>,
        resource_name: Option<&str>,
    ) -> Result<String, Error> {
        let mut sections = Vec::new();
        if let Some(name) = account_name {
            let grants = self.rights.try_list_account_grants(name)?;
            let heading = format!("the grants of the account {name}");
            let section = compose_rights_section(&heading, &grants);
            sections.push(section);
        }
        if let Some(name) = resource_name {
            let grants = self.rights.try_list_resource_grants(name)?;
            let heading = format!("the grants of the resource {name}");
            let section = compose_rights_section(&heading, &grants);
            sections.push(section);
        }
        Ok(sections.join("\n"))
    }
}

fn compose_rights_section(heading: &str, grants: &[Grant]) -> String {
    let mut lines = vec![format!("{heading}:")];
    if grants.is_empty() {
        lines.push("none".to_owned());
    }
    for grant in grants {
        lines.push(grant.to_string());
    }
    lines.join("\n")
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_permission::grant::parts::GrantParts;
    use transition_core_permission::principal::Principal;

    #[test]
    fn a_section_of_rights_names_every_grant_below_its_heading() {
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

        let section = compose_rights_section("the grants of the resource kvm", &grants);

        assert_eq!(
            section,
            "the grants of the resource kvm:\n\
             the account alice has kvm.use through a grant of its own, by device_group"
        );
    }

    #[test]
    fn a_section_without_grants_names_none() {
        let grants = Vec::new();

        let section = compose_rights_section("the grants of the account bob", &grants);

        assert_eq!(section, "the grants of the account bob:\nnone");
    }
}
