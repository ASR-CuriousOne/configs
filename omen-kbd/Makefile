# Build against the running kernel:  make        (out-of-tree module)
# Clean:                             make clean
obj-m := omen_kbd.o
KDIR  ?= /lib/modules/$(shell uname -r)/build

all:
	$(MAKE) -C $(KDIR) M=$(CURDIR) modules

clean:
	$(MAKE) -C $(KDIR) M=$(CURDIR) clean
