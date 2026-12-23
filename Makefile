.PHONY: build test app run install icon clean

build:
	swift build

test:
	swift test

app:
	./scripts/bundle.sh

run: app
	open dist/FastFire.app

install: app
	rm -rf /Applications/FastFire.app
	cp -R dist/FastFire.app /Applications/

icon:
	swift scripts/make-icon.swift .build/AppIcon.iconset
	iconutil -c icns .build/AppIcon.iconset -o Resources/AppIcon.icns

clean:
	rm -rf .build dist
