# Copy presence

The program that waits for the copies of a location with more than one copy, such as a partition of
a mirror. It receives the name of the location and the device of every copy, and ends at once when
all are there. Once the time bound of the devices has passed, it prints which copies are absent and
ends without an error as long as one copy is there, so a machine starts from the remaining disk of
a mirror. It ends with an error where every copy is absent. Whether the remaining copies suffice is
decided by the subpool that spans them.
