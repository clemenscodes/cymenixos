# Strata

- The Coder is a family of its own with half the experts, its own repository and its own expert
  profile. Every other size is the original model. The Coder ships the same vision encoder.
- `engineConfig` states the arguments that `setup.py` writes into `strata-<tag>.json`.
- From a context of 64K the KV cache is in RAM, and the VRAM this frees contains more experts.
- The vision encoder starts before the engine, which then sizes its cache of experts around it.
- `prepare` downloads the model, packs it and builds the MTP draft layer. It skips a finished step.
- The account belongs to `gpu-compute` where that group exists, because only this group may open the
  passthrough GPU.
- The server stores its settings beside its configuration, so the configuration is in the data
  directory. It reads the version of the engine from `BUILD.json` beside the binary.
- `LimitMEMLOCK` is unlimited because the engine pins part of the experts in RAM for the GPU.
- `launcher` states a program in front of the server, such as one that takes the lock of a GPU for its process tree.
  The service then runs it as root, and `setpriv` starts the server under the account with its groups. `HOME`, `USER`
  and `LOGNAME`, which systemd sets for a service with an account, are stated then. Without a launcher nothing changes.
- The main user starts and stops the model with `systemctl start strata`, without sudo.

## Packages

- `llamaCpp` is the commit that Strata pins as `LLAMA_CPP_COMMIT` in `setup.py`. It provides ggml for
  the engine and gguf-py for the tools.
- The monitor loads NVML by name, and the driver of NixOS is outside of the default library path, so
  the build writes the full path into it.
- `tools/vision` is a CMake project of its own. `STRATA_PORTABLE` prevents `GGML_NATIVE`, which would
  tune the code to the machine that builds it.
