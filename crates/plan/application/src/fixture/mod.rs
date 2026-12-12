pub mod clock;
pub mod composition;
pub mod error;
pub mod error_report;
pub mod kernel_parameter_reader;
pub mod pause;
pub mod plan_source;
pub mod process_replacement;
pub mod program_runner;

use core::cell::RefCell;
use core::time::Duration;
use std::rc::Rc;

use plan_core_plan::argument::Argument;
use plan_core_plan::invocation::Invocation;
use plan_core_plan::invocation::parts::InvocationParts;
use plan_core_plan::plan::Plan;
use plan_core_plan::plan::parts::PlanParts;
use plan_core_plan::retry::Retry;
use plan_core_plan::step::Step;
use plan_core_plan::step::name::Name;
use plan_core_plan::step::parts::StepParts;

use crate::command::Command;
use crate::conductor::Conductor;
use crate::conductor::parts::ConductorParts;
use clock::ClockFixture;
use composition::CompositionFixture;
use error_report::ErrorReportFixture;
use kernel_parameter_reader::KernelParameterReaderFixture;
use pause::PauseFixture;
use plan_source::PlanSourceFixture;
use process_replacement::ProcessReplacementFixture;
use program_runner::ProgramRunnerFixture;

pub fn command_line(command: &Command) -> String {
    let program = command.program();
    let arguments = command.arguments().iter().map(String::as_str);
    let words: Vec<&str> = core::iter::once(program).chain(arguments).collect();
    words.join(" ")
}

pub fn invocation_factory(program: &str, arguments: Vec<Argument>) -> Invocation {
    let parts = InvocationParts {
        program: program.to_owned(),
        arguments,
        environment: Vec::new(),
    };
    Invocation::from(parts)
}

pub fn step_factory(
    name: &str,
    program: &str,
    predecessors: &[&str],
    retry: Option<Retry>,
) -> Step {
    let invocation = invocation_factory(program, Vec::new());
    let predecessor_names = predecessors.iter().copied().map(Name::from).collect();
    let step_name = Name::from(name);
    let parts = StepParts {
        name: step_name,
        invocation,
        predecessors: predecessor_names,
        retry,
    };
    Step::from(parts)
}

pub fn plan_factory(
    steps: Vec<Step>,
    handoff: Option<Invocation>,
    rescue: Option<Invocation>,
) -> Plan {
    let parts = PlanParts {
        steps,
        handoff,
        rescue,
    };
    Plan::from(parts)
}

pub fn conductor_factory(
    plan: Plan,
    erroneous_programs: Vec<String>,
) -> Conductor<CompositionFixture> {
    let reports = Rc::new(RefCell::new(Vec::new()));
    let replacement_reports = Rc::clone(&reports);
    let time = Rc::new(RefCell::new(Duration::ZERO));
    let clock_time = Rc::clone(&time);
    let command_line = "console=ttyS0 init=/nix/store/generation/activation";
    let parts = ConductorParts {
        program_runner: ProgramRunnerFixture::from(erroneous_programs),
        process_replacement: ProcessReplacementFixture::from(replacement_reports),
        error_report: ErrorReportFixture::from(reports),
        kernel_parameter_reader: KernelParameterReaderFixture::from(command_line),
        pause: PauseFixture::from(time),
        clock: ClockFixture::from(clock_time),
        plan_source: PlanSourceFixture::from(plan),
    };
    Conductor::from(parts)
}
