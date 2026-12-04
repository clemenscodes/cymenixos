use std::io::Write as _;
use std::process::ExitCode;

use plan_application::conclusion::Conclusion;
use plan_application::conductor::Conductor;
use plan_application::conductor::parts::ConductorParts;

use crate::arguments::Arguments;
use crate::composition::Composition;

pub struct Program {
    conductor: Conductor<Composition>,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let plan_path = arguments.plan_path().clone();
        let parts = ConductorParts {
            program_runner: ().into(),
            process_replacement: ().into(),
            kernel_parameter_reader: ().into(),
            error_report: ().into(),
            pause: ().into(),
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
