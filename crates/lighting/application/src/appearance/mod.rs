use lighting_core_lighting::appearance;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Appearance {
    #[default]
    Illumination,
    Darkness,
}

impl From<Appearance> for appearance::Appearance {
    fn from(appearance: Appearance) -> Self {
        match appearance {
            Appearance::Illumination => Self::Illumination,
            Appearance::Darkness => Self::Darkness,
        }
    }
}

impl From<appearance::Appearance> for Appearance {
    fn from(appearance: appearance::Appearance) -> Self {
        match appearance {
            appearance::Appearance::Illumination => Self::Illumination,
            appearance::Appearance::Darkness => Self::Darkness,
        }
    }
}
