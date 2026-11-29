use crate::command::Command;
use crate::program_outcome::ProgramOutcome;

pub trait ProgramRunner {
    type Error: core::error::Error;

    fn try_complete_program(&self, command: &Command) -> Result<ProgramOutcome, Self::Error>;
}
