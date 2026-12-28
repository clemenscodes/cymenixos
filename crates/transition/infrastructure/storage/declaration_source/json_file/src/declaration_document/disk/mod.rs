use serde::Deserialize;
use transition_application::storage::declaration::disk_declaration::DiskDeclaration;
use transition_application::storage::declaration::disk_declaration::parts::DiskDeclarationParts;
use transition_application::storage::declaration::namespace::Namespace;
use transition_application::storage::declaration::role::Role;
use transition_application::storage::declaration::serial::Serial;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DiskDocument {
    role: String,
    serial: String,
    namespace: Option<u64>,
}

impl From<DiskDocument> for DiskDeclaration {
    fn from(document: DiskDocument) -> Self {
        let DiskDocument {
            role,
            serial,
            namespace,
        } = document;
        let parts = DiskDeclarationParts {
            role: Role::from(role),
            serial: Serial::from(serial),
            namespace: namespace.map(Namespace::from),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_disk_with_a_namespace_retains_it() -> Result<(), serde_json::Error> {
        let text = r#"{"role": "target", "serial": "S4EV", "namespace": 1}"#;
        let document: DiskDocument = serde_json::from_str(text)?;

        let disk = DiskDeclaration::from(document);

        let namespace = disk
            .maybe_namespace()
            .map(|namespace| namespace.identifier_count());
        assert_eq!(namespace, Some(1));
        assert_eq!(disk.serial().text(), "S4EV");
        Ok(())
    }
}
