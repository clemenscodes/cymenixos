use crate::composition::Composition;
use crate::fixture::capability_controller::CapabilityControllerFixture;
use crate::fixture::loader::LoaderFixture;
use crate::fixture::process_replacement::ProcessReplacementFixture;
use crate::fixture::session_source::SessionSourceFixture;
use crate::fixture::target_source::TargetSourceFixture;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct CompositionFixture;

impl Composition for CompositionFixture {
    type TargetSource = TargetSourceFixture;
    type SessionSource = SessionSourceFixture;
    type Loader = LoaderFixture;
    type CapabilityController = CapabilityControllerFixture;
    type ProcessReplacement = ProcessReplacementFixture;
}
