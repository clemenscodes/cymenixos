use plan_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type ProgramRunner = plan_adapter_program_runner_child_process::ProgramRunner;
    type ProcessReplacement = plan_adapter_process_replacement_execve::ProcessReplacement;
    type KernelParameterReader =
        plan_adapter_kernel_parameter_reader_proc_file_system::KernelParameterReader;
    type ErrorReport = plan_adapter_error_report_standard_error::ErrorReport;
    type Pause = plan_adapter_pause_thread::Pause;
    type Clock = plan_adapter_clock_instant::Clock;
    type PlanSource = plan_adapter_plan_source_json_file::PlanSource;
}
