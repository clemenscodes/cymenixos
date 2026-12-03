use core::cell::RefCell;

use crate::command::Command;
use crate::fixture::command_line;
use crate::fixture::error::FixtureError;
use crate::port::program_runner::ProgramRunner;
use crate::program_outcome::ProgramOutcome;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProgramRunnerFixture {
    erroneous_programs: RefCell<Vec<String>>,
    commands: RefCell<Vec<String>>,
}

impl From<Vec<String>> for ProgramRunnerFixture {
    fn from(erroneous_programs: Vec<String>) -> Self {
        Self {
            erroneous_programs: RefCell::new(erroneous_programs),
            commands: RefCell::default(),
        }
    }
}

impl ProgramRunnerFixture {
    pub fn commands(&self) -> Vec<String> {
        self.commands.borrow().clone()
    }
}

impl ProgramRunner for ProgramRunnerFixture {
    type Error = FixtureError;

    fn try_complete_program(&self, command: &Command) -> Result<ProgramOutcome, Self::Error> {
        let line = command_line(command);
        self.commands.borrow_mut().push(line);
        let mut erroneous_programs = self.erroneous_programs.borrow_mut();
        let program = command.program();
        let error_position = erroneous_programs
            .iter()
            .position(|erroneous_program| erroneous_program == program);
        let outcome = match error_position {
            Some(position) => {
                erroneous_programs.remove(position);
                ProgramOutcome::Error {
                    status_text: "exit status: 1".to_owned(),
                }
            }
            None => ProgramOutcome::Success,
        };
        Ok(outcome)
    }
}
