use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::profile_store::ProfileStore;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProfileStoreFixture {
    generations: RefCell<Vec<String>>,
}

impl ProfileStoreFixture {
    pub fn generations(&self) -> Vec<String> {
        self.generations.borrow().clone()
    }
}

impl ProfileStore for ProfileStoreFixture {
    type Error = FixtureError;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
        let mut generations = self.generations.borrow_mut();
        let maybe_newest = generations.last().map(String::as_str);
        if maybe_newest != Some(path) {
            generations.push(path.to_owned());
        }
        Ok(())
    }

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
        let generations = self.generations();
        Ok(generations)
    }

    fn try_remove_generation(&self, path: &str) -> Result<(), Self::Error> {
        self.generations
            .borrow_mut()
            .retain(|generation| generation != path);
        Ok(())
    }
}
