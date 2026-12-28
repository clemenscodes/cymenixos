use std::path::Path;

pub struct SwitchForwardingParts<'names> {
    pub local: &'names Path,
    pub machine_name: &'names str,
}
