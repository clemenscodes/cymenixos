use crate::composition::Composition;
use crate::transition::Transition;

pub struct NextStartParts<C: Composition> {
    pub transition: Transition<C>,
    pub privilege_elevation: C::PrivilegeElevation,
}
