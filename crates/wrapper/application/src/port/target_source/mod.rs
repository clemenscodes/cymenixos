pub trait TargetSource {
    type Error: core::error::Error;

    fn try_read_target(&self) -> Result<String, Self::Error>;
}
