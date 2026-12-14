# Firmware attempt

The variable of the firmware through which a start that the firmware makes itself and GRUB agree
that the firmware did not start an entry: `CymenixOSBootNext` of the vendor
`6c2f5d1e-8a3b-4c7d-9e2f-1a5b7c9d3e4f`, its `name`, `guid`, the `directory` of efivarfs and the
`file` of the variable there. `bootnext` of GRUB writes the number of the entry it hands to the
firmware into it, the program `firmware-attempt` of the menu of GRUB removes it once a start
succeeded, and the endpoint `dropbear` of the unlocking writes the number of the entry it started
from where the TPM releases no host key for a start the firmware made itself, and restarts, so GRUB
starts that generation itself, as the README of the menu of GRUB states. The platform states it, so
neither the menu nor the endpoint knows the other.
