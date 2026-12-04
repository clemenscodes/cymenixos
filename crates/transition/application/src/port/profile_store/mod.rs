pub trait ProfileStore {
    type Error: core::error::Error;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error>;

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error>;

    fn try_remove_generation(&self, path: &str) -> Result<(), Self::Error>;
}
