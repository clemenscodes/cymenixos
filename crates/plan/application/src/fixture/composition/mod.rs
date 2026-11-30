use crate::composition::Composition;
use crate::fixture::failure_report::FailureReportFixture;
use crate::fixture::kernel_parameter_reader::KernelParameterReaderFixture;
use crate::fixture::pause::PauseFixture;
use crate::fixture::plan_source::PlanSourceFixture;
use crate::fixture::process_replacement::ProcessReplacementFixture;
use crate::fixture::program_runner::ProgramRunnerFixture;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct CompositionFixture;

impl Composition for CompositionFixture {
    type ProgramRunner = ProgramRunnerFixture;
    type ProcessReplacement = ProcessReplacementFixture;
    type FailureReport = FailureReportFixture;
    type KernelParameterReader = KernelParameterReaderFixture;
    type Pause = PauseFixture;
    type PlanSource = PlanSourceFixture;
}
