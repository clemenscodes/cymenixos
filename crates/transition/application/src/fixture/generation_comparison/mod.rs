use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::generation_comparison::GenerationComparison;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct GenerationComparisonFixture {
    comparisons: RefCell<Vec<(String, String)>>,
}

impl GenerationComparisonFixture {
    pub fn comparisons(&self) -> Vec<(String, String)> {
        self.comparisons.borrow().clone()
    }
}

impl GenerationComparison for GenerationComparisonFixture {
    type Error = FixtureError;

    fn try_compare_generations(
        &self,
        current_generation: &str,
        next_generation: &str,
    ) -> Result<(), Self::Error> {
        let comparison = (current_generation.to_owned(), next_generation.to_owned());
        self.comparisons.borrow_mut().push(comparison);
        Ok(())
    }
}
