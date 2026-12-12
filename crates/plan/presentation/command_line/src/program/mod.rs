use std::io::Write as _;
use std::process::ExitCode;

use plan_adapter_program_runner_child_process::parts::ProgramRunnerParts;
use plan_application::conclusion::Conclusion;
use plan_application::conductor::Conductor;
use plan_application::conductor::parts::ConductorParts;

use crate::arguments::Arguments;
use crate::composition::Composition;

const KERNEL_LOG_REQUEST: &str = "kernel-log";

pub struct Program {
    conductor: Conductor<Composition>,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let plan_path = arguments.plan_path().clone();
        let relay_request = KERNEL_LOG_REQUEST.to_owned();
        let program_runner = ProgramRunnerParts { relay_request }.into();
        let parts = ConductorParts {
            program_runner,
            process_replacement: ().into(),
            kernel_parameter_reader: ().into(),
            error_report: ().into(),
            pause: ().into(),
            clock: ().into(),
            plan_source: plan_path.into(),
        };
        let conductor = Conductor::from(parts);
        Self { conductor }
    }
}

impl Program {
    #[must_use]
    pub fn exit_code(&self) -> ExitCode {
        match self.conductor.try_conduct_plan() {
            Ok(Conclusion::Completion) => ExitCode::SUCCESS,
            Err(error) => {
                writeln!(std::io::stderr(), "error: cymenixos plan: {error}").ok();
                ExitCode::FAILURE
            }
        }
    }
}
