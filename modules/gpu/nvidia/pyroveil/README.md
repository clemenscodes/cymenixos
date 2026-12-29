# Pyroveil

Pyroveil is an implicit Vulkan layer that is inactive unless `PYROVEIL=1`. `launch-re-requiem
%command%` in the launch options of Steam starts Resident Evil Requiem with it. The configuration
rewrites the compute and fragment shaders that make the GPU hang with Xid 109, and disables
`VK_NV_raw_access_chains`. It follows https://github.com/HansKristian-Work/pyroveil/pull/27.
