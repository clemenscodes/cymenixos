pub mod direction_document;

use lighting_core_lighting::Error;
use lighting_core_lighting::color::Color;
use lighting_core_lighting::direction::Direction;
use lighting_core_lighting::look::Look;
use lighting_core_lighting::look::parts::LookParts;
use lighting_core_lighting::percentage::Percentage;
use serde::Deserialize;

use direction_document::DirectionDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct LookDocument {
    effect: String,
    colors: Vec<String>,
    speed_percent: Option<i64>,
    brightness_percent: Option<i64>,
    direction: Option<DirectionDocument>,
}

impl TryFrom<LookDocument> for Look {
    type Error = Error;

    fn try_from(document: LookDocument) -> Result<Self, Self::Error> {
        let LookDocument {
            effect,
            colors,
            speed_percent,
            brightness_percent,
            direction,
        } = document;
        let colors = colors
            .iter()
            .map(|text| Color::try_from(text.as_str()))
            .collect::<Result<Vec<_>, _>>()?;
        let speed = speed_percent.map(Percentage::try_from).transpose()?;
        let brightness = brightness_percent.map(Percentage::try_from).transpose()?;
        let parts = LookParts {
            effect,
            colors,
            speed,
            brightness,
            direction: direction.map(Direction::from),
        };
        Ok(Self::from(parts))
    }
}
