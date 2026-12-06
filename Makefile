APP_NAME   := TouchPet
BUILD_DIR  := build
APP_BUNDLE := $(BUILD_DIR)/$(APP_NAME).app
CONFIG     ?= release
BIN_DIR    := $(shell swift build -c $(CONFIG) --show-bin-path)

# Command Line Tools ship the Swift Testing macro plugin but SwiftPM does not
# pass it to the compiler. Point the compiler at it when it is present;
# full Xcode installations do not need this.
TESTING_PLUGIN := $(wildcard /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib)
ifneq ($(TESTING_PLUGIN),)
TEST_FLAGS := -Xswiftc -load-plugin-library -Xswiftc $(TESTING_PLUGIN)
endif

.PHONY: all build app run test snapshots install uninstall clean

all: app

build:
	swift build -c $(CONFIG)

app: build
	@rm -rf "$(APP_BUNDLE)"
	@mkdir -p "$(APP_BUNDLE)/Contents/MacOS"
	@cp "$(BIN_DIR)/$(APP_NAME)" "$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@cp Resources/Info.plist "$(APP_BUNDLE)/Contents/Info.plist"
	@codesign --force --sign - "$(APP_BUNDLE)"
	@echo "Built $(APP_BUNDLE)"

run: app
	open "$(APP_BUNDLE)"

test:
	swift test $(TEST_FLAGS)

snapshots: build
	"$(BIN_DIR)/$(APP_NAME)" --snapshot docs/media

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
