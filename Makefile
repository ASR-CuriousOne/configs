# Common tasks. Run `make` (or `make help`) to list them.
.PHONY: help install deps dry-run test check driver driver-remove power lid-wifi boot login

help:           ## list tasks
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-14s %s\n", $$1, $$2}'

install:        ## link configs into ~ and build the theme
	./install.sh

deps:           ## same, and install missing packages first
	./install.sh --deps

dry-run:        ## show what install would do, change nothing
	./install.sh --dry-run

test:           ## run every test suite (design system + keyboard)
	cd design-system && python3 -m unittest discover -s tests -t .
	cd omen-kbd && python3 -m unittest discover -s tests -t .

check:          ## validate the active theme (renders + WCAG contrast)
	python3 design-system/ds.py check

driver:         ## install the OMEN keyboard driver (DKMS, needs sudo)
	sudo omen-kbd/install.sh

driver-remove:  ## uninstall the OMEN keyboard driver
	sudo omen-kbd/install.sh --remove

power:          ## let `ds` set the power profile (udev rule, needs sudo)
	sudo packages/power-access.sh

lid-wifi:       ## keep Wi-Fi on when the lid opens (OMEN 16, needs sudo)
	sudo packages/lid-wifi.sh

boot:           ## start faster, without failed services (needs sudo)
	sudo packages/boot.sh

login:          ## install the matching SDDM login screen (needs sudo)
	sudo packages/sddm-theme.sh
