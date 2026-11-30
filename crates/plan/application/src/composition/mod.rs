use crate::port::failure_report::FailureReport;
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;

pub trait Composition {
    type ProgramRunner: ProgramRunner;
    type ProcessReplacement: ProcessReplacement;
    type KernelParameterReader: KernelParameterReader;
    type FailureReport: FailureReport;
    type Pause: Pause;
    type PlanSource: PlanSource;
}
