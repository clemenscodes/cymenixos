use crate::fixture::error::FixtureError;
use crate::port::target_source::TargetSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct TargetSourceFixture {
    maybe_target: Option<String>,
}

impl From<Option<&str>> for TargetSourceFixture {
    fn from(maybe_target: Option<&str>) -> Self {
        let maybe_owned_target = maybe_target.map(str::to_owned);
        Self {
            maybe_target: maybe_owned_target,
        }
    }
}

impl TargetSource for TargetSourceFixture {
    type Error = FixtureError;

    fn try_read_target(&self) -> Result<String, Self::Error> {
        self.maybe_target
            .clone()
            .ok_or_else(|| FixtureError::from("the trailer is absent"))
    }
}
