#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Appearance {
    #[default]
    Illumination,
    Darkness,
}
