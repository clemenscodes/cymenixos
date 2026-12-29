# Elgato 4K Pro

The driver allocates its DMA memory at the start of every stream. With `iommu=pt` that memory must be
physically contiguous, and once the RAM is fragmented, for example by a guest that pins its memory, a
stream fails with -12. A translating domain accepts any pages. Only the IOMMU group of the card
changes. Its type can change only while no driver is bound, so the driver never loads by itself: udev
sets the type and then loads the driver.

`sc0710-dma-and-card-id.patch` lets a video chain use smaller segments where no block of 4 MiB is
free, and names the sound card `sc0710`.
