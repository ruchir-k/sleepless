INSTALL_DIR ?= $(HOME)/Applications

.PHONY: build test icon bundle install run

build:
	swift build

test:
	scripts/test.sh

icon:
	scripts/make-icon.sh

bundle: icon
	swift build -c release
	scripts/bundle.sh

install: bundle
	mkdir -p "$(INSTALL_DIR)"
	rm -rf "$(INSTALL_DIR)/Sleepless.app"
	cp -R Sleepless.app "$(INSTALL_DIR)/"
	codesign --force --sign - "$(INSTALL_DIR)/Sleepless.app"

run: bundle
	open Sleepless.app
