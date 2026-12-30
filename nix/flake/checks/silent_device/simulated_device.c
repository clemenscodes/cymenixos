#include <hidapi/hidapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum { AURA_PAGE = 0xFF72, AURA_USAGE = 0xA1, LAMP_PAGE = 0x59 };
enum { ASUS_VENDOR = 0x0B05, BOARD_PRODUCT = 0x1AA6 };

static void await_forever(void) {
  while (1) {
    pause();
  }
}

static struct hid_device_info *create_device(const char *path,
                                             unsigned short page,
                                             unsigned short usage) {
  struct hid_device_info *device = calloc(1, sizeof(*device));
  device->path = strdup(path);
  device->vendor_id = ASUS_VENDOR;
  device->product_id = BOARD_PRODUCT;
  device->serial_number = wcsdup(L"");
  device->manufacturer_string = wcsdup(L"AsusTek Computer Inc.");
  device->product_string = wcsdup(L"AURA LED Controller");
  device->usage_page = page;
  device->usage = usage;
  device->bus_type = HID_API_BUS_USB;
  return device;
}

int hid_init(void) { return 0; }

int hid_exit(void) { return 0; }

struct hid_device_info *hid_enumerate(unsigned short vendor,
                                      unsigned short product) {
  if ((vendor != 0 && vendor != ASUS_VENDOR) ||
      (product != 0 && product != BOARD_PRODUCT)) {
    return NULL;
  }
  struct hid_device_info *lamp = create_device("lamp_array", LAMP_PAGE, 1);
  lamp->next = create_device("aura", AURA_PAGE, AURA_USAGE);
  return lamp;
}

void hid_free_enumeration(struct hid_device_info *devices) { (void)devices; }

hid_device *hid_open_path(const char *path) {
  fprintf(stderr, "simulated_device: open %s\n", path);
  return calloc(1, 1);
}

void hid_close(hid_device *device) { free(device); }

int hid_write(hid_device *device, const unsigned char *data, size_t length) {
  (void)device;
  (void)data;
  return (int)length;
}

int hid_read(hid_device *device, unsigned char *data, size_t length) {
  (void)device;
  (void)data;
  (void)length;
  await_forever();
  return -1;
}

int hid_read_timeout(hid_device *device, unsigned char *data, size_t length,
                     int milliseconds) {
  (void)device;
  (void)data;
  (void)length;
  if (milliseconds < 0 || getenv("STUCK_DEVICE") != NULL) {
    await_forever();
  }
  usleep((useconds_t)milliseconds * 1000);
  return 0;
}
