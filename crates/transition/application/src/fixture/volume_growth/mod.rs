use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::volume_growth::Growth;
use crate::port::volume_growth::VolumeGrowth;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct VolumeGrowthFixture {
    enlargement_count: RefCell<u32>,
    runs: RefCell<Vec<String>>,
}

impl VolumeGrowthFixture {
    pub fn grant_enlargements(&self, count: u32) {
        *self.enlargement_count.borrow_mut() = count;
    }

    pub fn runs(&self) -> Vec<String> {
        self.runs.borrow().clone()
    }
}

impl VolumeGrowth for VolumeGrowthFixture {
    type Error = FixtureError;

    fn try_grow(&self, program: &str, mount_point: &str) -> Result<Growth, Self::Error> {
        let run = format!("{program} {mount_point}");
        self.runs.borrow_mut().push(run);
        let mut count = self.enlargement_count.borrow_mut();
        if *count == 0 {
            return Ok(Growth::Exhaustion);
        }
        *count -= 1;
        Ok(Growth::Enlargement)
    }
}
