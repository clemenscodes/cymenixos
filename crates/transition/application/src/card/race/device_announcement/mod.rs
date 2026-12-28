use super::device_notice::DeviceNotice;
use crate::port::card_reader::card_request::CardRequest;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceAnnouncement<'request> {
    pub notice: DeviceNotice,
    pub request: CardRequest<'request>,
}
