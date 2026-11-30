use crate::composition::Composition;

pub struct HandoffParts<C: Composition> {
    pub target_source: C::TargetSource,
    pub session_source: C::SessionSource,
    pub loader: C::Loader,
    pub capability_controller: C::CapabilityController,
    pub process_replacement: C::ProcessReplacement,
}
