mod arguments;
mod command;
mod composition;
mod program;
mod status_document;

use std::process::ExitCode;

use clap::Parser;

fn main() -> ExitCode {
    let arguments = arguments::Arguments::parse();
    let program = program::Program::from(arguments);
    program.exit_code()
}
