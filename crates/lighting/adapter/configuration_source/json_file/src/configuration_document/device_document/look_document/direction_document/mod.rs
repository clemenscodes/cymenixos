use lighting_core_lighting::direction::Direction;
use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum DirectionDocument {
    Left,
    Right,
    Top,
    Bottom,
    HorizontalAxis,
    VerticalAxis,
}

impl From<DirectionDocument> for Direction {
    fn from(document: DirectionDocument) -> Self {
        match document {
            DirectionDocument::Left => Self::Left,
            DirectionDocument::Right => Self::Right,
            DirectionDocument::Top => Self::Top,
            DirectionDocument::Bottom => Self::Bottom,
            DirectionDocument::HorizontalAxis => Self::HorizontalAxis,
            DirectionDocument::VerticalAxis => Self::VerticalAxis,
        }
    }
}
