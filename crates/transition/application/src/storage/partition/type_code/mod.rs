use core::fmt;

use transition_core_storage_partition::type_code;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TypeCode {
    type_code: type_code::TypeCode,
}

impl From<&str> for TypeCode {
    fn from(text: &str) -> Self {
        let type_code = type_code::TypeCode::from(text);
        Self { type_code }
    }
}

impl fmt::Display for TypeCode {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.type_code.fmt(formatter)
    }
}

impl From<TypeCode> for type_code::TypeCode {
    fn from(value: TypeCode) -> Self {
        value.type_code
    }
}

impl From<type_code::TypeCode> for TypeCode {
    fn from(type_code: type_code::TypeCode) -> Self {
        Self { type_code }
    }
}
