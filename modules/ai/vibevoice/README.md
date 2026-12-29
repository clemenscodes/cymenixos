# VibeVoice

`vibevoice "text" [--voice /path.wav] [-o out.wav] [-p]` sends a text to a small HTTP server. The
server loads the model once and answers `POST /generate` with a WAV file.

- Microsoft built and tested VibeVoice-1.5B with transformers 4.51.3. The version in nixpkgs no
  longer supports it, so `transformers.nix` builds that version. nixpkgs has newer `tokenizers` and
  `huggingface-hub` than it pins, and their interfaces are compatible, so the upper bounds are
  removed from the package and from its check at the start.
- `package.nix` relaxes the exact versions that vibevoice pins. gradio serves only the demo and is
  broken in nixpkgs, so it is no dependency.
