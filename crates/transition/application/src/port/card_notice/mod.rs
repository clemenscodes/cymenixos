pub trait CardNotice {
    fn show(&self, text: &str);

    fn close(&self);
}
