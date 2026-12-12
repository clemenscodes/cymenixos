use crate::composition::Composition;

pub struct ConductorParts<C: Composition> {
    pub program_runner: C::ProgramRunner,
    pub process_replacement: C::ProcessReplacement,
    pub error_report: C::ErrorReport,
    pub kernel_parameter_reader: C::KernelParameterReader,
    pub pause: C::Pause,
    pub clock: C::Clock,
    pub plan_source: C::PlanSource,
}
