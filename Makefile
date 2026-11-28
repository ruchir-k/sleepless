.PHONY: build test bundle run

build:
	swift build

test:
	scripts/test.sh

bundle:
	swift build -c release
	scripts/bundle.sh

run: bundle
	open Sleepless.app
