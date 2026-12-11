APP_NAME   := TouchPet
GAME_NAME  := MochiRun
BUILD_DIR  := build
APP_BUNDLE := $(BUILD_DIR)/$(APP_NAME).app
GAME_BUNDLE := $(BUILD_DIR)/$(GAME_NAME).app
ICON       := Resources/AppIcon.icns
GAME_ICON  := Resources/MochiRun.icns
GAME_PLIST := Resources/MochiRun-Info.plist
CONFIG     ?= release
STRIP      := strip -S
BIN_DIR    := $(shell swift build -c $(CONFIG) --show-bin-path)

# Swift release binaries keep a debug map in the Mach-O symbol table. That map
# contains absolute object-file paths, including the builder's home directory.
# Strip it before signing so published bundles contain no local paths.
# `make privacy-check` verifies the result and runs in CI after both bundles.

# Command Line Tools ship the Swift Testing macro plugin but SwiftPM does not
# pass it to the compiler. Point the compiler at it when it is present;
# full Xcode installations do not need this.
TESTING_PLUGIN := $(wildcard /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib)
ifneq ($(TESTING_PLUGIN),)
TEST_FLAGS := -Xswiftc -load-plugin-library -Xswiftc $(TESTING_PLUGIN)
endif

.PHONY: all build app run test snapshots icon install uninstall clean \
	mochirun-app mochirun-run mochirun-snapshots mochirun-icon privacy-check

all: app

build:
	swift build -c $(CONFIG)

app: build icon
	@rm -rf "$(APP_BUNDLE)"
	@mkdir -p "$(APP_BUNDLE)/Contents/MacOS" "$(APP_BUNDLE)/Contents/Resources"
	@cp "$(BIN_DIR)/$(APP_NAME)" "$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@$(STRIP) "$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@cp Resources/Info.plist "$(APP_BUNDLE)/Contents/Info.plist"
	@cp "$(ICON)" "$(APP_BUNDLE)/Contents/Resources/AppIcon.icns"
	@codesign --force --sign - "$(APP_BUNDLE)"
	@echo "Built $(APP_BUNDLE)"

run: app
	open "$(APP_BUNDLE)"

test:
	swift test $(TEST_FLAGS)

snapshots: build
	"$(BIN_DIR)/$(APP_NAME)" --snapshot docs/media

icon: build
	@"$(BIN_DIR)/$(APP_NAME)" --icons build/AppIcon.iconset
	@iconutil -c icns build/AppIcon.iconset -o "$(ICON)"
	@echo "Built $(ICON)"

mochirun-app: build mochirun-icon
	@rm -rf "$(GAME_BUNDLE)"
	@mkdir -p "$(GAME_BUNDLE)/Contents/MacOS" "$(GAME_BUNDLE)/Contents/Resources"
	@cp "$(BIN_DIR)/$(GAME_NAME)" "$(GAME_BUNDLE)/Contents/MacOS/$(GAME_NAME)"
	@$(STRIP) "$(GAME_BUNDLE)/Contents/MacOS/$(GAME_NAME)"
	@cp "$(GAME_PLIST)" "$(GAME_BUNDLE)/Contents/Info.plist"
	@cp "$(GAME_ICON)" "$(GAME_BUNDLE)/Contents/Resources/$(GAME_NAME).icns"
	@codesign --force --sign - "$(GAME_BUNDLE)"
	@echo "Built $(GAME_BUNDLE)"

mochirun-run: mochirun-app
	open "$(GAME_BUNDLE)"

mochirun-snapshots: build
	"$(BIN_DIR)/$(GAME_NAME)" --snapshot docs/media/mochirun

mochirun-icon: build
	@"$(BIN_DIR)/$(GAME_NAME)" --icons build/MochiRun.iconset
	@iconutil -c icns build/MochiRun.iconset -o "$(GAME_ICON)"
	@echo "Built $(GAME_ICON)"

privacy-check:
	@found=0; \
	for f in "$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)" \
		"$(GAME_BUNDLE)/Contents/MacOS/$(GAME_NAME)"; do \
		if [ -f "$$f" ]; then \
			found=1; \
			if LC_ALL=C grep -a -qE '/Users/|/home/' "$$f"; then \
				echo "error: $$f contains a local filesystem path"; \
				exit 1; \
			fi; \
		fi; \
	done; \
	[ "$$found" -eq 1 ] || { \
		echo "error: no app bundles found; run make app or make mochirun-app first"; \
		exit 1; \
	}
	@echo "Privacy check passed: no local filesystem paths in app bundles"

install: app
	@mkdir -p "$(HOME)/Applications"
	@rm -rf "$(HOME)/Applications/$(APP_NAME).app"
	@cp -R "$(APP_BUNDLE)" "$(HOME)/Applications/"
	@echo "Installed to ~/Applications/$(APP_NAME).app"

uninstall:
	@rm -rf "$(HOME)/Applications/$(APP_NAME).app"
	@echo "Removed ~/Applications/$(APP_NAME).app"

clean:
	swift package clean
	@rm -rf "$(BUILD_DIR)"
