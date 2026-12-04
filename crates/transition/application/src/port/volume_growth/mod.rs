#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Growth {
    Enlargement,
    Exhaustion,
}

pub trait VolumeGrowth {
    type Error: core::error::Error;

    fn try_grow(&self, program: &str, mount_point: &str) -> Result<Growth, Self::Error>;
}
