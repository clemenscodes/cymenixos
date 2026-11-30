use wrapper_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type TargetSource = wrapper_adapter_target_source_executable_trailer::TargetSource;
    type SessionSource = wrapper_adapter_session_source_etc_environment::SessionSource;
    type Loader = wrapper_adapter_loader_glibc::Loader;
    type CapabilityController = wrapper_adapter_capability_controller_linux::CapabilityController;
    type ProcessReplacement = wrapper_adapter_process_replacement_execve::ProcessReplacement;
}
