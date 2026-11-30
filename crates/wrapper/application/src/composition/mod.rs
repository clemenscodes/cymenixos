use crate::port::capability_controller::CapabilityController;
use crate::port::loader::Loader;
use crate::port::process_replacement::ProcessReplacement;
use crate::port::session_source::SessionSource;
use crate::port::target_source::TargetSource;

pub trait Composition {
    type TargetSource: TargetSource;
    type SessionSource: SessionSource;
    type Loader: Loader;
    type CapabilityController: CapabilityController;
    type ProcessReplacement: ProcessReplacement;
}
