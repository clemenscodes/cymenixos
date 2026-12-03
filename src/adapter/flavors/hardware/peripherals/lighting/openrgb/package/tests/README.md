# The cases of the package

The case calls the part `package` with an OpenRGB whose override receives a patch of nixpkgs,
and compares the patch that results with the expectation: the patch of nixpkgs, then the
substitution that disables every detector of OpenRGB by default and runs neither its hooks nor
its dynamic detectors.
