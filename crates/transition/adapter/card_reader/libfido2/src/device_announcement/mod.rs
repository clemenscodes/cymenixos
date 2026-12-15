use crate::CardRequest;
use crate::device_notice::DeviceNotice;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceAnnouncement<'request> {
    pub notice: DeviceNotice,
    pub request: CardRequest<'request>,
}
