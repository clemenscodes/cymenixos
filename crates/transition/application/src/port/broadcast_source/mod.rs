pub trait BroadcastSource {
    type Error: core::error::Error;

    fn try_read_broadcasts(&self) -> Result<Vec<String>, Self::Error>;
}
