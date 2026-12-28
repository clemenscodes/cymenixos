pub struct DocumentRequest<'request> {
    pub content: &'request [u8],
    pub name: &'request str,
    pub key: &'request [u8],
}
