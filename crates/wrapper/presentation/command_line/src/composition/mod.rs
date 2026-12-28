use wrapper_application::composition;

pub struct Composition;

impl composition::Composition for Composition {
    type TargetSource = wrapper_infrastructure_target_source_executable_trailer::TargetSource;
    type SessionSource = wrapper_infrastructure_session_source_etc_environment::SessionSource;
    type Loader = wrapper_infrastructure_loader_glibc::Loader;
    type CapabilityController =
        wrapper_infrastructure_capability_controller_linux::CapabilityController;
    type ProcessReplacement = wrapper_infrastructure_process_replacement_execve::ProcessReplacement;
}
