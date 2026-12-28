use serde::Deserialize;
use serde::Serialize;
use transition_application::entry::Entry;
use transition_application::entry::capabilities::Capabilities;
use transition_application::entry::content::Content;
use transition_application::entry::mode::Mode;
use transition_application::entry::parts::EntryParts;

use crate::Error;
use crate::error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize, Serialize)]
#[serde(tag = "kind", rename_all = "snake_case", deny_unknown_fields)]
pub enum EntryDocument {
    Link {
        path: String,
        target: String,
    },
    File {
        path: String,
        source: String,
        mode: String,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        capabilities: Option<String>,
    },
    Directory {
        path: String,
        mode: String,
    },
}

fn try_parse_mode(path: &str, text: &str) -> Result<Mode, Error> {
    Mode::try_from(text).map_err(|source| {
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: source.to_string(),
        })
    })
}

fn try_parse_capabilities(path: &str, text: &str) -> Result<Capabilities, Error> {
    Capabilities::try_from(text).map_err(|source| {
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: source.to_string(),
        })
    })
}

impl TryFrom<EntryDocument> for Entry {
    type Error = Error;

    fn try_from(document: EntryDocument) -> Result<Self, Self::Error> {
        let parts = match document {
            EntryDocument::Link { path, target } => EntryParts {
                path,
                content: Content::Link { target },
            },
            EntryDocument::File {
                path,
                source,
                mode,
                capabilities,
            } => EntryParts {
                content: Content::File {
                    source,
                    mode: try_parse_mode(&path, &mode)?,
                    capabilities: capabilities
                        .map(|text| try_parse_capabilities(&path, &text))
                        .transpose()?,
                },
                path,
            },
            EntryDocument::Directory { path, mode } => EntryParts {
                content: Content::Directory {
                    mode: try_parse_mode(&path, &mode)?,
                },
                path,
            },
        };
        Ok(Self::from(parts))
    }
}

impl TryFrom<&Entry> for EntryDocument {
    type Error = Error;

    fn try_from(entry: &Entry) -> Result<Self, Self::Error> {
        let path = entry.path().to_owned();
        match entry.content() {
            Content::Link { target } => Ok(Self::Link {
                path,
                target: target.clone(),
            }),
            Content::File {
                source,
                mode,
                capabilities,
            } => Ok(Self::File {
                path,
                source: source.clone(),
                mode: mode.to_string(),
                capabilities: capabilities.map(|value| value.to_string()),
            }),
            Content::Directory { mode } => Ok(Self::Directory {
                path,
                mode: mode.to_string(),
            }),
            Content::Mirror { .. } => Err(Error::from(ErrorParts {
                path,
                description: "mirror not expanded".to_owned(),
            })),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn entry_factory(content: Content) -> Entry {
        Entry::from(EntryParts {
            path: "/etc/hostname".to_owned(),
            content,
        })
    }

    #[test]
    fn an_entry_of_every_kind_survives_a_round_trip_through_text()
    -> Result<(), Box<dyn core::error::Error>> {
        let entries = vec![
            entry_factory(Content::Link {
                target: "usr/bin".to_owned(),
            }),
            entry_factory(Content::File {
                source: "/nix/store/a-hostname".to_owned(),
                mode: Mode::from(0o4755),
                capabilities: None,
            }),
            entry_factory(Content::Directory {
                mode: Mode::from(0o700),
            }),
        ];

        let documents: Vec<EntryDocument> = entries
            .iter()
            .map(EntryDocument::try_from)
            .collect::<Result<_, Error>>()?;
        let text = serde_json::to_string(&documents)?;
        let decoded: Vec<EntryDocument> = serde_json::from_str(&text)?;
        let round_trip: Result<Vec<Entry>, Error> =
            decoded.into_iter().map(Entry::try_from).collect();

        assert_eq!(round_trip, Ok(entries));
        Ok(())
    }

    #[test]
    fn a_file_with_capabilities_is_recorded_with_their_text_and_survives_a_round_trip() {
        let entry = Capabilities::try_from("cap_ipc_lock+ep")
            .map(|capabilities| {
                entry_factory(Content::File {
                    source: "/nix/store/a-keyring/bin/gnome-keyring-daemon".to_owned(),
                    mode: Mode::from(0o755),
                    capabilities: Some(capabilities),
                })
            })
            .map_err(|error| error.to_string());

        let text = entry.clone().and_then(|value| {
            let document = EntryDocument::try_from(&value).map_err(|error| error.to_string())?;
            serde_json::to_string(&document).map_err(|error| error.to_string())
        });
        let round_trip = text.clone().and_then(|value| {
            let document: EntryDocument =
                serde_json::from_str(&value).map_err(|error| error.to_string())?;
            Entry::try_from(document).map_err(|error| error.to_string())
        });

        let expectation = r#"{"kind":"file","path":"/etc/hostname","source":"/nix/store/a-keyring/bin/gnome-keyring-daemon","mode":"0755","capabilities":"cap_ipc_lock=ep"}"#;
        assert_eq!(text, Ok(expectation.to_owned()));
        assert_eq!(round_trip, entry);
    }

    #[test]
    fn a_file_without_capabilities_is_recorded_without_the_field()
    -> Result<(), Box<dyn core::error::Error>> {
        let entry = entry_factory(Content::File {
            source: "/nix/store/a-hostname".to_owned(),
            mode: Mode::from(0o644),
            capabilities: None,
        });

        let document = EntryDocument::try_from(&entry)?;
        let value = serde_json::to_value(&document)?;

        let expectation = serde_json::json!({"kind": "file", "path": "/etc/hostname", "source": "/nix/store/a-hostname", "mode": "0644"});
        assert_eq!(value, expectation);
        Ok(())
    }

    #[test]
    fn a_mode_is_recorded_as_octal_text() {
        let entry = entry_factory(Content::Directory {
            mode: Mode::from(0o700),
        });

        let document = EntryDocument::try_from(&entry);

        let expectation = Ok(EntryDocument::Directory {
            path: "/etc/hostname".to_owned(),
            mode: "0700".to_owned(),
        });
        assert_eq!(document, expectation);
    }

    #[test]
    fn a_mirror_is_never_recorded() {
        let entry = entry_factory(Content::Mirror {
            source: "/nix/store/a-programs/bin".to_owned(),
        });

        let document = EntryDocument::try_from(&entry);

        assert!(document.is_err());
    }

    #[test]
    fn a_document_of_the_kind_mirror_is_an_error() {
        let text =
            r#"{"path": "/usr/bin", "kind": "mirror", "source": "/nix/store/a-programs/bin"}"#;

        let document: Result<EntryDocument, _> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
