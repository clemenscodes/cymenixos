pub trait WakeSender {
    type Error: core::error::Error;

    fn try_send_packet(&self, packet: &[u8], target: &str) -> Result<(), Self::Error>;
}
