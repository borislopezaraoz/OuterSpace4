# Build targets for JSRunner and Pod binaries and their examples.
COMMON_SOURCES := $(shell find Sources -name '*.swift' ! -path 'Sources/JSRunner/main.swift' ! -path 'Sources/Pod/main.swift' | sort)
JSRUNNER_MAIN := Sources/JSRunner/main.swift
POD_MAIN := Sources/Pod/main.swift
TEST_SOURCES := $(shell find Tests -name '*.swift' | sort)
BUILD_DIR := build
JSRUNNER_BIN := $(BUILD_DIR)/jsrunner
POD_BIN := $(BUILD_DIR)/pod-runner
TEST_BIN := $(BUILD_DIR)/tests

.PHONY: jsrunner pod test jsrunner-examples pods-examples clean

jsrunner: $(JSRUNNER_BIN)

pod: $(POD_BIN)

$(JSRUNNER_BIN): $(COMMON_SOURCES) $(JSRUNNER_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(JSRUNNER_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore

$(POD_BIN): $(COMMON_SOURCES) $(POD_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(POD_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore

$(TEST_BIN): $(COMMON_SOURCES) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(TEST_SOURCES) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore

test: $(TEST_BIN)
	@$(TEST_BIN)

jsrunner-examples: $(JSRUNNER_BIN)
	@$(JSRUNNER_BIN) Examples/JSRunner/sync_example.js
	@$(JSRUNNER_BIN) Examples/JSRunner/async_example.js

pods-examples: $(POD_BIN)
	@$(POD_BIN)

clean:
	@rm -rf $(BUILD_DIR)
