mod error;

use core::convert::Infallible;
use std::os::unix::process::CommandExt;
use std::process;

use wrapper_application::port::process_replacement;
use wrapper_core_handoff::invocation::Invocation;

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

    fn try_replace_process(&self, invocation: &Invocation) -> Result<Infallible, Self::Error> {
        let arguments = invocation.arguments();
        let program = invocation.program();
        let mut command = process::Command::new(program);
        if let Some(program_name) = arguments.first() {
            command.arg0(program_name);
        }
        let remaining_arguments = arguments.iter().skip(1);
        command.args(remaining_arguments);
        for variable in invocation.variables() {
            let name = variable.name();
            let value = variable.value();
            command.env(name, value);
        }
        let source = command.exec();
        Err(Error::from(source.to_string()))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use process_replacement::ProcessReplacement as _;
    use std::ffi::OsString;
    use wrapper_core_handoff::invocation::parts::InvocationParts;

    #[test]
    fn a_program_that_does_not_exist_leaves_the_process_and_is_an_error() {
        let invocation = Invocation::from(InvocationParts {
            program: "/nix/store/a-absence/bin/absence".to_owned(),
            arguments: vec![OsString::from("absence")],
            variables: Vec::new(),
        });

        let outcome = ProcessReplacement.try_replace_process(&invocation);

        let Err(error) = outcome;
        assert_eq!(
            error.description(),
            "No such file or directory (os error 2)"
        );
    }
}
