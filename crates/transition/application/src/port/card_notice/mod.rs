pub trait CardNotice: Sync {
    fn show(&self, text: &str);

    fn close(&self);
}
