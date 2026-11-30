pub trait Loader {
    fn dropped_variable_names(&self) -> Vec<String>;
}
