use crate::fixture::error::FixtureError;
use crate::port::source::broadcast::BroadcastSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct BroadcastSourceFixture {
    broadcasts: Vec<String>,
}

impl From<&[&str]> for BroadcastSourceFixture {
    fn from(broadcasts: &[&str]) -> Self {
        Self {
            broadcasts: broadcasts.iter().copied().map(str::to_owned).collect(),
        }
    }
}

impl BroadcastSource for BroadcastSourceFixture {
    type Error = FixtureError;

    fn try_read_broadcasts(&self) -> Result<Vec<String>, Self::Error> {
        Ok(self.broadcasts.clone())
    }
}
