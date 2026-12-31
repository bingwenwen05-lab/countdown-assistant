SHELL := /bin/bash
.PHONY: test build app verify run zip clean icon

test:
	swift test

build:
	swift build -c release

app:
	bash scripts/build-app.sh

verify: app
	bash scripts/verify-app.sh dist/CountdownAssistant.app

run: app
	open dist/CountdownAssistant.app

zip: app
	mkdir -p artifacts
	ditto -c -k --keepParent dist/CountdownAssistant.app artifacts/CountdownAssistant-macOS.zip

clean:
	rm -rf .build dist artifacts

icon:
	python3 scripts/make_icon.py
