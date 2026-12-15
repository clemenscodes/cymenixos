pub trait PassphraseSource {
    type Error: core::error::Error;

    fn try_read_passphrase(&self, prompt: &str) -> Result<String, Self::Error>;

    fn try_read_pin(&self, prompt: &str) -> Result<String, Self::Error> {
        self.try_read_passphrase(prompt)
    }

    fn try_read_new_passphrase(&self, prompt: &str) -> Result<String, Self::Error>;

    fn stop_requests(&self);
}
