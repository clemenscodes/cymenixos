# The cases of the image writer

Every case calls `platform.image_writer` with a pool of one disk and one partition of ext4 and
compares the root it yields, the order of its errors and the record of its disk with the
expectation.
