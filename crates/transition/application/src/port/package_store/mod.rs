pub trait PackageStore {
    type Error: core::error::Error;

    fn try_realise_generation(&self, store_path: &str, root: &str) -> Result<String, Self::Error>;
}
