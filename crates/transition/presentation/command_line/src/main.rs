mod arguments;
mod composition;
mod explanation_lines;
mod program;

use std::ffi::OsStr;
use std::path::Path;
use std::process::ExitCode;

use clap::Parser;

use arguments::Arguments;
use arguments::command::Command;

const PROGRAM_NAME: &str = "cymenixos";

fn wrapper_presence() -> bool {
    let Some(invocation_name) = std::env::args_os().next() else {
        return false;
    };
    let file_name = Path::new(&invocation_name).file_name();
    file_name != Some(OsStr::new(PROGRAM_NAME))
}

fn main() -> ExitCode {
    if wrapper_presence() {
        let wrapper = wrapper_presentation_command_line::program::Program::from(());
        return wrapper.exit_code();
    }
    let arguments = Arguments::parse();
    match arguments.command().clone() {
        Command::Transition(request) => program::Program::from(request).exit_code(),
        Command::Plan(plan_arguments) => {
            plan_presentation_command_line::program::Program::from(plan_arguments).exit_code()
        }
        Command::KernelLog(kernel_log_arguments) => {
            plan_presentation_command_line::kernel_log::KernelLog::from(kernel_log_arguments)
                .exit_code()
        }
        Command::Lighting(lighting_arguments) => {
            lighting_presentation_command_line::program::Program::from(lighting_arguments)
                .exit_code()
        }
    }
}
