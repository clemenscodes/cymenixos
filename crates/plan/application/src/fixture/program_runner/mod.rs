use core::cell::RefCell;

use crate::command::Command;
use crate::fixture::command_line;
use crate::fixture::error::FixtureError;
use crate::port::program_runner::ProgramRunner;
use crate::program_outcome::ProgramOutcome;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProgramRunnerFixture {
    failures: RefCell<Vec<String>>,
    commands: RefCell<Vec<String>>,
}

impl From<Vec<String>> for ProgramRunnerFixture {
    fn from(failures: Vec<String>) -> Self {
        Self {
            failures: RefCell::new(failures),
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
        let mut failures = self.failures.borrow_mut();
        let program = command.program();
        let failure_position = failures.iter().position(|failure| failure == program);
        let outcome = match failure_position {
            Some(position) => {
                failures.remove(position);
                ProgramOutcome::Failure {
                    status_text: "exit status: 1".to_owned(),
                }
            }
            None => ProgramOutcome::Success,
        };
        Ok(outcome)
    }
}
