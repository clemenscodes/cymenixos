use crate::composition::Composition;

pub struct ConductorParts<C: Composition> {
    pub program_runner: C::ProgramRunner,
    pub process_replacement: C::ProcessReplacement,
    pub failure_report: C::FailureReport,
    pub kernel_parameter_reader: C::KernelParameterReader,
    pub pause: C::Pause,
    pub plan_source: C::PlanSource,
}
