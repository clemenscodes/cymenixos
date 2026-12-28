use lighting_core_lighting::direction;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Direction {
    Left,
    Right,
    Top,
    Bottom,
    HorizontalAxis,
    VerticalAxis,
}

impl From<Direction> for direction::Direction {
    fn from(direction: Direction) -> Self {
        match direction {
            Direction::Left => Self::Left,
            Direction::Right => Self::Right,
            Direction::Top => Self::Top,
            Direction::Bottom => Self::Bottom,
            Direction::HorizontalAxis => Self::HorizontalAxis,
            Direction::VerticalAxis => Self::VerticalAxis,
        }
    }
}

impl From<direction::Direction> for Direction {
    fn from(direction: direction::Direction) -> Self {
        match direction {
            direction::Direction::Left => Self::Left,
            direction::Direction::Right => Self::Right,
            direction::Direction::Top => Self::Top,
            direction::Direction::Bottom => Self::Bottom,
            direction::Direction::HorizontalAxis => Self::HorizontalAxis,
            direction::Direction::VerticalAxis => Self::VerticalAxis,
        }
    }
}
