use crate::port::clock::Clock;
use crate::port::error_report::ErrorReport;
use crate::port::kernel_parameter_reader::KernelParameterReader;
use crate::port::pause::Pause;
use crate::port::plan_source::PlanSource;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::program_runner::ProgramRunner;

pub trait Composition {
    type ProgramRunner: ProgramRunner;
    type ProcessReplacement: ProcessReplacement;
    type KernelParameterReader: KernelParameterReader;
    type ErrorReport: ErrorReport;
    type Pause: Pause;
    type Clock: Clock;
    type PlanSource: PlanSource;
}
