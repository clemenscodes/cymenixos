use crate::port::loader::Loader;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct LoaderFixture;

impl Loader for LoaderFixture {
    fn dropped_variable_names(&self) -> Vec<String> {
        vec!["LD_LIBRARY_PATH".to_owned(), "TMPDIR".to_owned()]
    }
}
