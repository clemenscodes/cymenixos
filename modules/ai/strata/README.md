# Strata

`model` chooses the model and its size, and `context` the length of the context, by default the longest the model
supports. The model reads images unless `vision.enable` is false.

- The names with `GSQ-RCO` are Qwen4-35B-A3B. The model fits whole into the memory of a card with 24 GB, and its
  context goes up to 1048576 tokens.
- Every other name is Qwen3.8-Flash-Next, whose experts are partly in RAM, with a context up to 262144 tokens.

## Qwen4-35B-A3B

- The engine is compiled for the shape of one model, so `geometry` of the package is `q4_lite` here and `flash_next`
  for Qwen3.8-Flash-Next. A change between the two families therefore needs another build of the engine.
- All sizes read the same n-gram table, so `prepare` downloads it once and links it beside each model under the name of
  its second shard, which the engine expects there.
- The engine reads the experts from the downloaded file, so `prepare` writes only the index, the converted dense tensors
  and the tokenizer.
- The MTP draft layer is a block of the model file. The keys `qwen4_mtp` of the configuration name it, and the server
  turns them into the arguments of the engine.
- The expert profile is uniform, since a card that contains every expert needs no ranking.

## Qwen3.8-Flash-Next

- The Coder is a family of its own with half the experts, its own repository and its own expert
  profile. Every other size is the original model. The Coder ships the same vision encoder.
- From a context of 64K the KV cache is in RAM, and the VRAM this frees contains more experts.

## Service

- `engineConfig` states the arguments that `setup.py` writes into `strata-<tag>.json`.
- `--prefill auto` reads a prompt in the largest chunks the memory allows, up to 32768 tokens on one NVIDIA card and
  8192 on several. `setup.py` writes 4096 for Qwen4-35B-A3B, which reads long prompts slower. The size of the chunks
  changes the rounding slightly.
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

- Strata has its own kernels and its own reader of GGUF, so neither package needs llama.cpp.
- The package retains the directories `terminal` and `engine` of the repository, because the tools and the server find
  each other through them.
- The monitor loads NVML by name, and the driver of NixOS is outside of the default library path, so
  the build writes the full path into it.
- `terminal/tools/vision` is a CMake project of its own. `STRATA_PORTABLE` prevents `GGML_NATIVE`, which would
  tune the code to the machine that builds it.
