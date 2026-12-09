use crate::composition::Composition;

pub struct NetworkWakeParts<C: Composition> {
    pub wake_sender: C::WakeSender,
    pub broadcast_source: C::BroadcastSource,
}
