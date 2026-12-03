use lighting_core_lighting::color::Color;

use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Writer {
    bytes: Vec<u8>,
}

impl From<()> for Writer {
    fn from((): ()) -> Self {
        Self::default()
    }
}

impl Writer {
    pub fn bytes(&self) -> &[u8] {
        &self.bytes
    }

    pub fn push_u16(&mut self, value: u16) {
        self.bytes.extend_from_slice(&value.to_le_bytes());
    }

    pub fn push_u32(&mut self, value: u32) {
        self.bytes.extend_from_slice(&value.to_le_bytes());
    }

    pub fn push_i32(&mut self, value: i32) {
        self.bytes.extend_from_slice(&value.to_le_bytes());
    }

    pub fn push_bytes(&mut self, bytes: &[u8]) {
        self.bytes.extend_from_slice(bytes);
    }

    pub fn try_push_count(&mut self, count: usize, subject: &str) -> Result<(), Error> {
        let value = u16::try_from(count).map_err(|_| Error::Magnitude {
            subject: subject.to_owned(),
        })?;
        self.push_u16(value);
        Ok(())
    }

    pub fn try_push_text(&mut self, text: &str) -> Result<(), Error> {
        let length = text.len() + 1;
        self.try_push_count(length, "name length")?;
        self.bytes.extend_from_slice(text.as_bytes());
        self.bytes.push(0);
        Ok(())
    }

    pub fn push_color(&mut self, color: Color) {
        let bytes = [color.red(), color.green(), color.blue(), 0];
        self.bytes.extend_from_slice(&bytes);
    }

    pub fn try_push_colors(&mut self, colors: &[Color]) -> Result<(), Error> {
        self.try_push_count(colors.len(), "color count")?;
        for color in colors {
            self.push_color(*color);
        }
        Ok(())
    }

    pub fn try_sized(&self) -> Result<Self, Error> {
        let length = self.bytes.len() + 4;
        let size = u32::try_from(length).map_err(|_| Error::Magnitude {
            subject: "request size".to_owned(),
        })?;
        let mut sized = Self::default();
        sized.push_u32(size);
        sized.push_bytes(&self.bytes);
        Ok(sized)
    }
}
