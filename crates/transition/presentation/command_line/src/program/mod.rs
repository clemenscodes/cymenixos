use std::path::Path;
use std::process::ExitCode;

use transition_application::Error;
use transition_application::transition::Transition;
use transition_application::transition::TransitionParts;

use crate::arguments::Arguments;
use crate::arguments::Request;
use crate::composition::Composition;

pub struct Program {
    request: Request,
    transition: Transition<Composition>,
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
        Self {
            request,
            transition,
        }
    }
}

impl Program {
    pub fn exit_code(&self) -> ExitCode {
        let outcome: Result<String, Error> = match &self.request {
            Request::Activate { entry } => {
                let entry_path = Path::new(entry);
                let generation_path = if entry_path.is_dir() {
                    entry_path
                } else {
                    entry_path.parent().unwrap_or(entry_path)
                };
                let generation = generation_path.display().to_string();
                self.transition
                    .try_activate(&generation)
                    .map(|()| format!("activated {generation}"))
            }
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
