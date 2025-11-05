# User-facing targets -------------------------------------------------------

.PHONY: jsrunner pod test jsrunner-examples pods-examples clean

# Build the JSRunner command-line tool
jsrunner: $(JSRUNNER_BIN)

# Build the Pod runner (loads a pod directory and executes it)
pod: $(POD_BIN)

# Build and run the full Swift test suite
test: $(TEST_BIN)
	@$(TEST_BIN)

# Run both JSRunner example scripts (sync + async)
jsrunner-examples: $(JSRUNNER_BIN)
	@$(JSRUNNER_BIN) Examples/JSRunner/sync_example.js
	@$(JSRUNNER_BIN) Examples/JSRunner/async_example.js

# Run the Windows pod example (requires the aerospace CLI)
pods-examples: $(POD_BIN)
	@$(POD_BIN) Examples/Pods/Windows

# Remove all build artefacts
clean:
	@rm -rf $(BUILD_DIR)

# Implementation details ----------------------------------------------------

BUILD_DIR      := build
JSRUNNER_MAIN  := Sources/JSRunner/main.swift
POD_MAIN       := Sources/Pod/main.swift
COMMON_SOURCES := $(shell find Sources -type f -name '*.swift' ! -path '$(JSRUNNER_MAIN)' ! -path '$(POD_MAIN)' | sort)
TEST_SOURCES   := $(shell find Tests -type f -name '*.swift' | sort)
JSRUNNER_BIN   := $(BUILD_DIR)/jsrunner
POD_BIN        := $(BUILD_DIR)/pod-runner
TEST_BIN       := $(BUILD_DIR)/tests

$(JSRUNNER_BIN): $(COMMON_SOURCES) $(JSRUNNER_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(JSRUNNER_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore

$(POD_BIN): $(COMMON_SOURCES) $(POD_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(POD_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore

$(TEST_BIN): $(COMMON_SOURCES) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(TEST_SOURCES) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore
