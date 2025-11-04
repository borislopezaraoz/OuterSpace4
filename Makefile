# Helper targets for building, testing, and running the JS runner CLI.
SWIFT_SOURCES := $(shell find Sources -name '*.swift' ! -path 'Sources/JSRunner/main.swift' ! -path 'Sources/Pods/main.swift' | sort)
TEST_SOURCES := $(shell find Tests -name '*.swift' | sort)
SWIFT_MAIN := Sources/JSRunner/main.swift
BUILD_DIR := build
BIN := $(BUILD_DIR)/JSRunner
TEST_BIN := $(BUILD_DIR)/jsrunner-examples

.PHONY: compile test examples clean

compile: $(BIN)

$(BIN): $(SWIFT_SOURCES) $(SWIFT_MAIN)
	@mkdir -p $(BUILD_DIR)
	swiftc $(SWIFT_MAIN) $(SWIFT_SOURCES) -o $(BIN) -framework JavaScriptCore

test: $(TEST_BIN)
	$(TEST_BIN)

$(TEST_BIN): $(TEST_SOURCES) $(SWIFT_SOURCES)
	@mkdir -p $(BUILD_DIR)
	swiftc $(TEST_SOURCES) $(SWIFT_SOURCES) -o $(TEST_BIN) -framework JavaScriptCore

examples: compile
	$(BIN) Examples/JSRunner/sync_example.js
	$(BIN) Examples/JSRunner/async_example.js

clean:
	rm -rf $(BUILD_DIR)
