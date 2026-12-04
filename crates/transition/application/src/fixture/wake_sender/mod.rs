use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::wake_sender::WakeSender;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct WakeSenderFixture {
    packets: RefCell<Vec<(Vec<u8>, String)>>,
}

impl WakeSenderFixture {
    pub fn packets(&self) -> Vec<(Vec<u8>, String)> {
        self.packets.borrow().clone()
    }
}

impl WakeSender for WakeSenderFixture {
    type Error = FixtureError;

    fn try_send_packet(&self, packet: &[u8], target: &str) -> Result<(), Self::Error> {
        self.packets
            .borrow_mut()
            .push((packet.to_vec(), target.to_owned()));
        Ok(())
    }
}
