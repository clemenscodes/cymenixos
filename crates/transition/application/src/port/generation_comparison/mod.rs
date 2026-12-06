pub trait GenerationComparison {
    type Error: core::error::Error;

    fn try_compare_generations(
        &self,
        current_generation: &str,
        next_generation: &str,
    ) -> Result<(), Self::Error>;
}
