#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Direction {
    Left,
    Right,
    Top,
    Bottom,
    HorizontalAxis,
    VerticalAxis,
}
