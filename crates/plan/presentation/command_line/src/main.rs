mod arguments;
mod composition;
mod program;

use std::process::ExitCode;

use clap::Parser;

fn main() -> ExitCode {
    let arguments = arguments::Arguments::parse();
    let program = program::Program::from(arguments);
    program.exit_code()
}
