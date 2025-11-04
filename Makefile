# Build targets for JSRunner and Pod binaries and their examples.
SWIFT_COMMON := $(shell find Sources -name '*.swift' ! -path 'Sources/JSRunner/main.swift' ! -path 'Sources/Pods/main.swift' | sort)
JSRUNNER_MAIN := Sources/JSRunner/main.swift
POD_MAIN := Sources/Pods/main.swift
TEST_SOURCES := $(shell find Tests -name '*.swift' | sort)
BUILD_DIR := build
JSRUNNER_BIN := $(BUILD_DIR)/jsrunner
POD_BIN := $(BUILD_DIR)/pod-runner
TEST_BIN := $(BUILD_DIR)/tests

.PHONY: jsrunner pod test jsrunner-examples pods-examples clean

jsrunner: $(JSRUNNER_BIN)

pod: $(POD_BIN)

$(JSRUNNER_BIN): $(SWIFT_COMMON) $(JSRUNNER_MAIN)
	@mkdir -p $(BUILD_DIR)
	swiftc $(JSRUNNER_MAIN) $(SWIFT_COMMON) -o $@ -framework JavaScriptCore

$(POD_BIN): $(SWIFT_COMMON) $(POD_MAIN)
	@mkdir -p $(BUILD_DIR)
	swiftc $(POD_MAIN) $(SWIFT_COMMON) -o $@ -framework JavaScriptCore

$(TEST_BIN): $(SWIFT_COMMON) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	swiftc $(TEST_SOURCES) $(SWIFT_COMMON) -o $@ -framework JavaScriptCore

test: $(TEST_BIN)
	$(TEST_BIN)

jsrunner-examples: $(JSRUNNER_BIN)
	$(JSRUNNER_BIN) Examples/JSRunner/sync_example.js
	$(JSRUNNER_BIN) Examples/JSRunner/async_example.js

pods-examples: $(POD_BIN)
	$(POD_BIN) Examples/Pods/Greeter
	$(POD_BIN) Examples/Pods/Windows

clean:
	rm -rf $(BUILD_DIR)
