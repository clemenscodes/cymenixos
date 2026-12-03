use lighting_core_lighting::color::Color;
use lighting_core_lighting::color::parts::ColorParts;

use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Reader<'bytes> {
    bytes: &'bytes [u8],
    position: usize,
}

impl<'bytes> From<&'bytes [u8]> for Reader<'bytes> {
    fn from(bytes: &'bytes [u8]) -> Self {
        Self { bytes, position: 0 }
    }
}

impl<'bytes> Reader<'bytes> {
    pub fn try_take(&mut self, length: usize) -> Result<&'bytes [u8], Error> {
        let position = self.position;
        let truncation = Error::Truncation { position, length };
        let end = position
            .checked_add(length)
            .ok_or_else(|| truncation.clone())?;
        let slice = self.bytes.get(position..end).ok_or(truncation)?;
        self.position = end;
        Ok(slice)
    }

    pub fn try_take_array<const LENGTH: usize>(&mut self) -> Result<[u8; LENGTH], Error> {
        let position = self.position;
        let slice = self.try_take(LENGTH)?;
        <[u8; LENGTH]>::try_from(slice).map_err(|_| Error::Truncation {
            position,
            length: LENGTH,
        })
    }

    pub fn try_u16(&mut self) -> Result<u16, Error> {
        let bytes = self.try_take_array()?;
        Ok(u16::from_le_bytes(bytes))
    }

    pub fn try_u32(&mut self) -> Result<u32, Error> {
        let bytes = self.try_take_array()?;
        Ok(u32::from_le_bytes(bytes))
    }

    pub fn try_i32(&mut self) -> Result<i32, Error> {
        let bytes = self.try_take_array()?;
        Ok(i32::from_le_bytes(bytes))
    }

    pub fn try_count(&mut self) -> Result<usize, Error> {
        let count = self.try_u16()?;
        Ok(usize::from(count))
    }

    pub fn try_text(&mut self) -> Result<String, Error> {
        let length = self.try_count()?;
        let position = self.position;
        let bytes = self.try_take(length)?;
        let text = core::str::from_utf8(bytes).map_err(|error| Error::Text {
            position,
            description: error.to_string(),
        })?;
        Ok(text.trim_end_matches('\0').to_owned())
    }

    pub fn try_color(&mut self) -> Result<Color, Error> {
        let [red, green, blue, _] = self.try_take_array::<4>()?;
        Ok(Color::from(ColorParts { red, green, blue }))
    }

    pub fn try_colors(&mut self) -> Result<Vec<Color>, Error> {
        let count = self.try_count()?;
        (0..count).map(|_| self.try_color()).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_text_that_is_no_utf8_is_an_error_with_its_position_and_its_reason() {
        let bytes = [2, 0, 0xff, 0x41];
        let mut reader = Reader::from(&bytes[..]);

        let text = reader.try_text();

        let expectation = Err(Error::Text {
            position: 2,
            description: "invalid utf-8 sequence of 1 bytes from index 0".to_owned(),
        });
        assert_eq!(text, expectation);
    }
}
