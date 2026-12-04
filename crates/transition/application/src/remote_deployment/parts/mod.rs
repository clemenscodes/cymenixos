use crate::composition::Composition;

pub struct RemoteDeploymentParts<C: Composition> {
    pub remote_host: C::RemoteHost,
}
