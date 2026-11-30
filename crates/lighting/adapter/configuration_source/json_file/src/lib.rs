mod configuration_document;
mod error;

use std::fs;
use std::path::PathBuf;

use lighting_application::port::configuration_source;
use lighting_core_lighting::configuration::Configuration;

use configuration_document::ConfigurationDocument;
pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ConfigurationSource {
    path: PathBuf,
}

impl From<PathBuf> for ConfigurationSource {
    fn from(path: PathBuf) -> Self {
        Self { path }
    }
}

impl configuration_source::ConfigurationSource for ConfigurationSource {
    type Error = Error;

    fn try_read_configuration(&self) -> Result<Configuration, Self::Error> {
        let path_text = self.path.display().to_string();
        let text = fs::read_to_string(&self.path).map_err(|error| Error::Read {
            path: path_text.clone(),
            description: error.to_string(),
        })?;
        let document: ConfigurationDocument =
            serde_json::from_str(&text).map_err(|error| Error::Decode {
                path: path_text.clone(),
                description: error.to_string(),
            })?;
        Configuration::try_from(document).map_err(|error| Error::Value {
            path: path_text,
            description: error.to_string(),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_document_names_its_servers_and_the_looks_of_its_devices()
    -> Result<(), Box<dyn core::error::Error>> {
        let text = r#"{"servers": [{"host": "127.0.0.1", "port": 6742}], "devices": [{"controller": {"name": "DRAM", "serial": null}, "looks": {"illumination": {"effect": "Static", "colors": ["FFFFFF"], "speed_percent": null, "brightness_percent": 50, "direction": "left"}, "darkness": null}, "zones": [{"name": "Header", "size": 60}]}]}"#;

        let document: ConfigurationDocument = serde_json::from_str(text)?;

        let configuration = Configuration::try_from(document)?;
        let servers: Vec<String> = configuration
            .servers()
            .iter()
            .map(ToString::to_string)
            .collect();
        let effects: Vec<&str> = configuration
            .devices()
            .iter()
            .map(|device| device.illumination().effect())
            .collect();
        assert_eq!(servers, vec!["127.0.0.1:6742"]);
        assert_eq!(effects, vec!["Static"]);
        Ok(())
    }

    #[test]
    fn a_color_that_is_no_color_is_refused() -> Result<(), serde_json::Error> {
        let text = r#"{"servers": [], "devices": [{"controller": {"name": "DRAM", "serial": null}, "looks": {"illumination": {"effect": "Static", "colors": ["white"], "speed_percent": null, "brightness_percent": null, "direction": null}, "darkness": null}, "zones": []}]}"#;

        let document: ConfigurationDocument = serde_json::from_str(text)?;

        let outcome = Configuration::try_from(document);
        let expectation = Err(lighting_core_lighting::Error::ColorForm {
            text: "white".to_owned(),
        });
        assert_eq!(outcome, expectation);
        Ok(())
    }
}
