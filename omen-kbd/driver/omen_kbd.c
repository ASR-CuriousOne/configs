// SPDX-License-Identifier: GPL-2.0
/*
 * omen_kbd — 4-zone RGB keyboard backlight for HP OMEN / Victus laptops.
 *
 * Talks to the same HP BIOS WMI method that OMEN Gaming Hub uses on Windows:
 *   GUID 5FB7F034-2C63-45E9-BE91-3D44E2C707E4, command 0x20009 ("four-zone").
 * The firmware keeps a 128-byte colour table; zone RGB triplets start at
 * byte 25 (zone 0 = 25..27, zone 1 = 28..30, ...). Colours are written by
 * reading the table, patching the triplets and writing the whole table back.
 *
 * Coexists with the in-kernel hp_wmi driver (it only calls the BIOS method,
 * it does not claim WMI events), so performance profiles keep working.
 *
 * Build: `make` here (against the running kernel); install system-wide with
 * ../install.sh (DKMS, autoload, udev permissions).
 *
 * sysfs: /sys/devices/platform/omen-kbd/
 *   zones       rw  "RRGGBB RRGGBB RRGGBB RRGGBB" (one value = all zones)
 *   zone0..3    rw  "RRGGBB"
 *   brightness  rw  raw firmware brightness byte (decimal)
 *   table       ro  hex dump of the firmware colour table (debugging)
 */
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/acpi.h>
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/platform_device.h>
#include <linux/slab.h>
#include <linux/sysfs.h>

#define HPWMI_BIOS_GUID         "5FB7F034-2C63-45E9-BE91-3D44E2C707E4"
#define HPWMI_SIGNATURE         0x55434553  /* "SECU" */
#define HPWMI_FOURZONE          0x20009

#define FOURZONE_COLOR_GET      2
#define FOURZONE_COLOR_SET      3
#define FOURZONE_BRIGHT_GET     4
#define FOURZONE_BRIGHT_SET     5

#define TABLE_SIZE              128
#define ZONE_OFFSET             25
#define ZONE_COUNT              4

struct bios_args {
	u32 signature;
	u32 command;
	u32 commandtype;
	u32 datasize;
	u8 data[TABLE_SIZE];
};

struct bios_return {
	u32 sigpass;
	u32 return_code;
};

static DEFINE_MUTEX(kbd_lock);
static struct platform_device *kbd_pdev;

/* WMI method id encodes the expected output size (same scheme as hp-wmi). */
static int outsize_to_mid(int outsize)
{
	if (outsize > 1024)
		return 5;
	if (outsize > 128)
		return 4;
	if (outsize > 4)
		return 3;
	if (outsize > 0)
		return 2;
	return 1;
}

/*
 * One BIOS call. `buf` holds `insize` bytes of input and receives up to
 * `outsize` bytes of output. Returns 0, a negative errno, or the positive
 * firmware return code.
 */
static int bios_call(u32 commandtype, u8 *buf, int insize, int outsize)
{
	struct acpi_buffer output = { ACPI_ALLOCATE_BUFFER, NULL };
	struct acpi_buffer input;
	struct bios_return *ret;
	union acpi_object *obj;
	struct bios_args *args;
	acpi_status status;
	int rc, len;

	args = kzalloc(sizeof(*args), GFP_KERNEL);
	if (!args)
		return -ENOMEM;

	args->signature = HPWMI_SIGNATURE;
	args->command = HPWMI_FOURZONE;
	args->commandtype = commandtype;
	/* The firmware rejects datasize 0 (AE_AML_OPERAND_VALUE), even for
	 * "get" calls: always declare at least 4 bytes, as hp-wmi does. */
	args->datasize = max(insize, 4);
	if (insize)
		memcpy(args->data, buf, insize);

	input.length = sizeof(*args);
	input.pointer = args;

	status = wmi_evaluate_method(HPWMI_BIOS_GUID, 0, outsize_to_mid(outsize),
				     &input, &output);
	kfree(args);
	if (ACPI_FAILURE(status))
		return -EIO;

	obj = output.pointer;
	if (!obj || obj->type != ACPI_TYPE_BUFFER ||
	    obj->buffer.length < sizeof(*ret)) {
		rc = -EINVAL;
		goto out;
	}

	ret = (struct bios_return *)obj->buffer.pointer;
	rc = ret->return_code;
	if (rc || !outsize)
		goto out;

	len = min_t(int, outsize, obj->buffer.length - sizeof(*ret));
	memcpy(buf, obj->buffer.pointer + sizeof(*ret), len);
	memset(buf + len, 0, outsize - len);
out:
	kfree(obj);
	return rc;
}

/* Positive firmware return codes are not errnos: report them as -EIO. */
static int fw_errno(int rc)
{
	return rc > 0 ? -EIO : rc;
}

static int read_table(u8 *table)
{
	memset(table, 0, TABLE_SIZE);
	return bios_call(FOURZONE_COLOR_GET, table, TABLE_SIZE, TABLE_SIZE);
}

static int write_table(u8 *table)
{
	return bios_call(FOURZONE_COLOR_SET, table, TABLE_SIZE, 0);
}

/* read_table() under the lock, as an errno: what every "show" needs. */
static int read_table_locked(u8 *table)
{
	int rc;

	mutex_lock(&kbd_lock);
	rc = read_table(table);
	mutex_unlock(&kbd_lock);
	return fw_errno(rc);
}

static const u8 *zone_rgb(const u8 *table, int zone)
{
	return &table[ZONE_OFFSET + zone * 3];
}

static int parse_rgb(const char *s, u8 rgb[3])
{
	char hex[7];
	u32 v;

	if (*s == '#')
		s++;
	if (strlen(s) < 6)
		return -EINVAL;
	memcpy(hex, s, 6);
	hex[6] = '\0';
	if (kstrtou32(hex, 16, &v))
		return -EINVAL;
	rgb[0] = v >> 16;
	rgb[1] = v >> 8;
	rgb[2] = v;
	return 0;
}

/* Set zones [first, first+n) to colours[]; n == ZONE_COUNT with one colour = all. */
static int set_zones(int first, int n, u8 colours[][3])
{
	u8 table[TABLE_SIZE];
	int i, rc;

	mutex_lock(&kbd_lock);
	rc = read_table(table);
	if (!rc) {
		for (i = 0; i < n; i++)
			memcpy(&table[ZONE_OFFSET + (first + i) * 3], colours[i], 3);
		rc = write_table(table);
	}
	mutex_unlock(&kbd_lock);
	return fw_errno(rc);
}

/* ── sysfs ─────────────────────────────────────────────────────────────── */

static ssize_t zones_show(struct device *dev, struct device_attribute *attr, char *buf)
{
	u8 table[TABLE_SIZE];
	int rc, i, len = 0;

	rc = read_table_locked(table);
	if (rc)
		return rc;
	for (i = 0; i < ZONE_COUNT; i++) {
		const u8 *c = zone_rgb(table, i);

		len += sysfs_emit_at(buf, len, "%02X%02X%02X%c", c[0], c[1], c[2],
				     i == ZONE_COUNT - 1 ? '\n' : ' ');
	}
	return len;
}

static ssize_t zones_store(struct device *dev, struct device_attribute *attr,
			   const char *buf, size_t count)
{
	u8 colours[ZONE_COUNT][3];
	char *copy, *cur, *tok;
	int n = 0, rc;

	copy = kstrndup(buf, count, GFP_KERNEL);
	if (!copy)
		return -ENOMEM;
	cur = copy;
	while ((tok = strsep(&cur, " ,\t\n")) && n < ZONE_COUNT) {
		if (!*tok)
			continue;
		rc = parse_rgb(tok, colours[n]);
		if (rc)
			goto out;
		n++;
	}
	rc = -EINVAL;
	if (n == 1) {
		for (n = 1; n < ZONE_COUNT; n++)
			memcpy(colours[n], colours[0], 3);
	} else if (n != ZONE_COUNT) {
		goto out;
	}
	rc = set_zones(0, ZONE_COUNT, colours);
out:
	kfree(copy);
	return rc ? rc : count;
}
static DEVICE_ATTR(zones, 0664, zones_show, zones_store);   /* group-writable: see udev rule */

/* zone0..zone3 share these handlers: the zone number is the last character
 * of the attribute's name. */
static int attr_zone(const struct device_attribute *attr)
{
	return attr->attr.name[4] - '0';
}

static ssize_t zone_show(struct device *dev, struct device_attribute *attr, char *buf)
{
	u8 table[TABLE_SIZE];
	const u8 *c;
	int rc;

	rc = read_table_locked(table);
	if (rc)
		return rc;
	c = zone_rgb(table, attr_zone(attr));
	return sysfs_emit(buf, "%02X%02X%02X\n", c[0], c[1], c[2]);
}

static ssize_t zone_store(struct device *dev, struct device_attribute *attr,
			  const char *buf, size_t count)
{
	u8 colour[1][3];
	int rc;

	rc = parse_rgb(skip_spaces(buf), colour[0]);
	if (!rc)
		rc = set_zones(attr_zone(attr), 1, colour);
	return rc ? rc : count;
}

#define ZONE_ATTR(n) \
	static struct device_attribute dev_attr_zone##n = __ATTR(zone##n, 0664, zone_show, zone_store)
ZONE_ATTR(0);
ZONE_ATTR(1);
ZONE_ATTR(2);
ZONE_ATTR(3);

static ssize_t brightness_show(struct device *dev, struct device_attribute *attr, char *buf)
{
	u8 data[TABLE_SIZE] = { 0 };
	int rc;

	mutex_lock(&kbd_lock);
	rc = bios_call(FOURZONE_BRIGHT_GET, data, 0, 4);
	mutex_unlock(&kbd_lock);
	if (rc)
		return fw_errno(rc);
	return sysfs_emit(buf, "%u\n", data[0]);
}

static ssize_t brightness_store(struct device *dev, struct device_attribute *attr,
				const char *buf, size_t count)
{
	u8 data[TABLE_SIZE] = { 0 };
	int rc;

	if (kstrtou8(buf, 0, &data[0]))
		return -EINVAL;
	mutex_lock(&kbd_lock);
	rc = bios_call(FOURZONE_BRIGHT_SET, data, 1, 0);
	mutex_unlock(&kbd_lock);
	if (rc)
		return fw_errno(rc);
	return count;
}
static DEVICE_ATTR(brightness, 0664, brightness_show, brightness_store);   /* group-writable: see udev rule */

static ssize_t table_show(struct device *dev, struct device_attribute *attr, char *buf)
{
	u8 table[TABLE_SIZE];
	int rc, i, len = 0;

	rc = read_table_locked(table);
	if (rc)
		return rc;
	for (i = 0; i < TABLE_SIZE; i++)
		len += sysfs_emit_at(buf, len, "%02x%c", table[i], (i % 16 == 15) ? '\n' : ' ');
	return len;
}
static DEVICE_ATTR_RO(table);

static struct attribute *kbd_attrs[] = {
	&dev_attr_zones.attr,
	&dev_attr_zone0.attr,
	&dev_attr_zone1.attr,
	&dev_attr_zone2.attr,
	&dev_attr_zone3.attr,
	&dev_attr_brightness.attr,
	&dev_attr_table.attr,
	NULL,
};
ATTRIBUTE_GROUPS(kbd);

/* ── init ──────────────────────────────────────────────────────────────── */

static int __init omen_kbd_init(void)
{
	u8 table[TABLE_SIZE];
	int rc;

	if (!wmi_has_guid(HPWMI_BIOS_GUID))
		return -ENODEV;

	/* Probe is read-only: if the firmware can't report a colour table,
	 * this machine has no four-zone keyboard and we load nothing. */
	rc = read_table(table);
	if (rc) {
		pr_info("four-zone colour table not available (rc=%d)\n", rc);
		return -ENODEV;
	}
	pr_info("zones: %*phN %*phN %*phN %*phN\n",
		3, &table[ZONE_OFFSET], 3, &table[ZONE_OFFSET + 3],
		3, &table[ZONE_OFFSET + 6], 3, &table[ZONE_OFFSET + 9]);

	kbd_pdev = platform_device_alloc("omen-kbd", PLATFORM_DEVID_NONE);
	if (!kbd_pdev)
		return -ENOMEM;
	kbd_pdev->dev.groups = kbd_groups;
	rc = platform_device_add(kbd_pdev);
	if (rc) {
		platform_device_put(kbd_pdev);
		return rc;
	}
	return 0;
}

static void __exit omen_kbd_exit(void)
{
	platform_device_unregister(kbd_pdev);
}

module_init(omen_kbd_init);
module_exit(omen_kbd_exit);

MODULE_DESCRIPTION("HP OMEN four-zone RGB keyboard backlight");
MODULE_LICENSE("GPL");
