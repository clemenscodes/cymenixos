use serde::Deserialize;
use serde::Serialize;
use transition_application::entry::Entry;
use transition_application::entry::capabilities::Capabilities;
use transition_application::entry::content::Content;
use transition_application::entry::mode::Mode;
use transition_application::entry::parts::EntryParts;
use transition_application::entry::value_error::ValueError;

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
    Mirror {
        path: String,
        source: String,
    },
}

impl TryFrom<EntryDocument> for Entry {
    type Error = ValueError;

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
                path,
                content: Content::File {
                    source,
                    mode: Mode::try_from(mode.as_str())?,
                    capabilities: capabilities
                        .as_deref()
                        .map(Capabilities::try_from)
                        .transpose()?,
                },
            },
            EntryDocument::Directory { path, mode } => EntryParts {
                path,
                content: Content::Directory {
                    mode: Mode::try_from(mode.as_str())?,
                },
            },
            EntryDocument::Mirror { path, source } => EntryParts {
                path,
                content: Content::Mirror { source },
            },
        };
        Ok(Self::from(parts))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const DOCUMENT: &str = r#"[
        {"path": "/bin", "kind": "link", "target": "usr/bin"},
        {"path": "/etc/hostname", "kind": "file", "source": "/nix/store/a-hostname", "mode": "0644"},
        {"path": "/root", "kind": "directory", "mode": "0700"},
        {"path": "/usr/bin", "kind": "mirror", "source": "/nix/store/a-programs/bin"},
        {"path": "/usr/bin/unix_chkpwd", "kind": "file", "source": "/nix/store/a-pam/bin/unix_chkpwd", "mode": "4755"}
    ]"#;

    fn try_decode_entries(text: &str) -> Result<Vec<Entry>, String> {
        let documents: Vec<EntryDocument> =
            serde_json::from_str(text).map_err(|error| error.to_string())?;
        documents
            .into_iter()
            .map(|document| Entry::try_from(document).map_err(|error| error.to_string()))
            .collect()
    }

    #[test]
    fn a_document_of_every_kind_becomes_its_entries() -> Result<(), String> {
        let text = DOCUMENT;

        let entries = try_decode_entries(text)?;

        let contents: Vec<&Content> = entries.iter().map(Entry::content).collect();
        assert_eq!(entries.len(), 5);
        assert_eq!(
            contents.first(),
            Some(&&Content::Link {
                target: "usr/bin".to_owned()
            })
        );
        assert_eq!(
            contents.get(1),
            Some(&&Content::File {
                source: "/nix/store/a-hostname".to_owned(),
                mode: Mode::from(0o644),
                capabilities: None
            })
        );
        assert_eq!(
            contents.get(2),
            Some(&&Content::Directory {
                mode: Mode::from(0o700)
            })
        );
        assert_eq!(
            contents.get(3),
            Some(&&Content::Mirror {
                source: "/nix/store/a-programs/bin".to_owned()
            })
        );
        assert_eq!(
            contents.get(4),
            Some(&&Content::File {
                source: "/nix/store/a-pam/bin/unix_chkpwd".to_owned(),
                mode: Mode::from(0o4755),
                capabilities: None
            })
        );
        Ok(())
    }

    #[test]
    fn a_field_the_format_does_not_know_is_an_error() {
        let text = r#"[{"path": "/bin", "kind": "link", "target": "usr/bin", "owner": "root"}]"#;

        let entries = try_decode_entries(text);

        assert!(entries.is_err());
    }

    #[test]
    fn an_unknown_kind_is_an_error() {
        let text = r#"[{"path": "/bin", "kind": "socket"}]"#;

        let entries = try_decode_entries(text);

        assert!(entries.is_err());
    }

    #[test]
    fn a_mode_that_is_not_octal_is_an_error() {
        let text = r#"[{"path": "/root", "kind": "directory", "mode": "rwx"}]"#;

        let entries = try_decode_entries(text);

        assert!(entries.is_err());
    }

    #[test]
    fn a_file_with_capabilities_becomes_an_entry_with_them() {
        let text = r#"[{"path": "/usr/bin/Hyprland", "kind": "file", "source": "/nix/store/a-hyprland/bin/Hyprland", "mode": "0755", "capabilities": "cap_sys_nice+ep"}]"#;

        let entries = try_decode_entries(text);

        let capabilities =
            Capabilities::try_from("cap_sys_nice+ep").map_err(|error| error.to_string());
        let expectation = capabilities.map(|value| {
            vec![Entry::from(EntryParts {
                path: "/usr/bin/Hyprland".to_owned(),
                content: Content::File {
                    source: "/nix/store/a-hyprland/bin/Hyprland".to_owned(),
                    mode: Mode::from(0o755),
                    capabilities: Some(value),
                },
            })]
        });
        assert_eq!(entries, expectation);
    }

    #[test]
    fn a_file_whose_capabilities_are_null_has_no_capabilities() -> Result<(), String> {
        let text = r#"[{"path": "/usr/bin/sudo", "kind": "file", "source": "/nix/store/a-sudo/bin/sudo", "mode": "4755", "capabilities": null}]"#;

        let entries = try_decode_entries(text)?;

        let contents: Vec<Content> = entries
            .iter()
            .map(|entry| entry.content().clone())
            .collect();
        let expectation = vec![Content::File {
            source: "/nix/store/a-sudo/bin/sudo".to_owned(),
            mode: Mode::from(0o4755),
            capabilities: None,
        }];
        assert_eq!(contents, expectation);
        Ok(())
    }

    #[test]
    fn capabilities_that_cap_from_text_cannot_read_are_an_error() {
        let text = r#"[{"path": "/usr/bin/Hyprland", "kind": "file", "source": "/nix/store/a-hyprland/bin/Hyprland", "mode": "0755", "capabilities": "cap_sys_nice+x"}]"#;

        let entries = try_decode_entries(text);

        let expectation =
            Err("capabilities cap_sys_nice+x: invalid clause cap_sys_nice+x".to_owned());
        assert_eq!(entries, expectation);
    }
}
