use crate::composition::Composition;

pub struct RemoteSwitchParts<C: Composition> {
    pub remote_host: C::RemoteHost,
}
