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
        generations.retain(|generation| generation != path);
        generations.push(path.to_owned());
        Ok(())
    }

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
        let generations = self.generations();
        Ok(generations)
    }

    fn try_read_generation_ordinal(&self, path: &str) -> Result<Option<u64>, Self::Error> {
        let generations = self.generations.borrow();
        let maybe_position = generations.iter().position(|generation| generation == path);
        Ok(maybe_position.and_then(|position| u64::try_from(position + 1).ok()))
    }

    fn try_remove_generation(&self, path: &str) -> Result<(), Self::Error> {
        self.generations
            .borrow_mut()
            .retain(|generation| generation != path);
        Ok(())
    }
}
