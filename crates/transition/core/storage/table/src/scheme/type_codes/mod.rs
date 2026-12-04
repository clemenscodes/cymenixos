use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
pub mod parts;

use transition_core_storage_partition::kind::Kind;

use crate::type_code::TypeCode;
use parts::TypeCodesParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TypeCodes {
    data: TypeCode,
    efi_system: TypeCode,
    bios_boot: Option<TypeCode>,
}

impl From<TypeCodesParts> for TypeCodes {
    fn from(parts: TypeCodesParts) -> Self {
        let TypeCodesParts {
            data,
            efi_system,
            bios_boot,
        } = parts;
        Self {
            data,
            efi_system,
            bios_boot,
        }
    }
}

impl TypeCodes {
    #[must_use]
    pub fn maybe_type_code(&self, kind: Kind) -> Option<&TypeCode> {
        match kind {
            Kind::Data => Some(&self.data),
            Kind::EfiSystem => Some(&self.efi_system),
            Kind::BiosBoot => self.bios_boot.as_ref(),
        }
    }
}

impl Layer for TypeCodes {
    type Layer = DomainLayer;
}

impl ValueObject for TypeCodes {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_kind_without_a_type_code_has_none() {
        let parts = TypeCodesParts {
            data: TypeCode::from("83"),
            efi_system: TypeCode::from("ef"),
            bios_boot: None,
        };

        let type_codes = TypeCodes::from(parts);

        assert_eq!(type_codes.maybe_type_code(Kind::BiosBoot), None);
        assert_eq!(
            type_codes.maybe_type_code(Kind::EfiSystem),
            Some(&TypeCode::from("ef"))
        );
    }
}
