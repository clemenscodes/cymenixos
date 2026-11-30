mod error;

use core::convert::Infallible;
use std::os::unix::process::CommandExt;
use std::process;

use plan_application::command::Command;
use plan_application::port::process_replacement;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ProcessReplacement;

impl From<()> for ProcessReplacement {
    fn from((): ()) -> Self {
        Self
    }
}

impl process_replacement::ProcessReplacement for ProcessReplacement {
    type Error = Error;

    fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error> {
        let program = command.program();
        let arguments = command.arguments();
        let mut process_command = process::Command::new(program);
        process_command.args(arguments);
        for variable in command.environment() {
            let name = variable.name();
            let value = variable.value();
            process_command.env(name, value);
        }
        let source = process_command.exec();
        Err(Error {
            description: source.to_string(),
        })
    }
}
