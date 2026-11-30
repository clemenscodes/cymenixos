mod composition;
mod program;

use std::process::ExitCode;

fn main() -> ExitCode {
    let program = program::Program::from(());
    program.exit_code()
}
