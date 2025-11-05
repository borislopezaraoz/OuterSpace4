BUILD_DIR      := build
COMMON_SOURCES := $(shell find Sources -type f -name '*.swift' ! -path '*/main.swift' | sort)
JSRUNNER_MAIN  := Sources/JSRunner/main.swift
JSRUNNER_BIN   := $(BUILD_DIR)/jsrunner
POD_MAIN       := Sources/Pod/main.swift
POD_BIN        := $(BUILD_DIR)/pod-runner
TEST_SOURCES   := $(shell find Tests -type f -name '*.swift' | sort)
TEST_BIN       := $(BUILD_DIR)/tests

# USER FACING TARGETS

.PHONY: jsrunner pod test jsrunner-examples pods-examples clean

# Build the JSRunner command-line tool
jsrunner: $(JSRUNNER_BIN)

# Build the Pod runner
pod: $(POD_BIN)

# Build and run the full Swift test suite
test: $(TEST_BIN)
	@$(TEST_BIN)

# Run both JSRunner example scripts (sync + async)
jsrunner-examples: $(JSRUNNER_BIN)
	@$(JSRUNNER_BIN) Examples/JSRunner/sync_example.js
	@$(JSRUNNER_BIN) Examples/JSRunner/async_example.js

# Run the Windows pod example
pods-examples: $(POD_BIN)
	@$(POD_BIN) Examples/Pods/Windows

# Remove all build artefacts
clean:
	@rm -rf $(BUILD_DIR)

# INTERNAL TARGETS

$(JSRUNNER_BIN): $(COMMON_SOURCES) $(JSRUNNER_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(JSRUNNER_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore -framework AppKit -framework WebKit

$(POD_BIN): $(COMMON_SOURCES) $(POD_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(POD_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore -framework AppKit -framework WebKit

$(TEST_BIN): $(COMMON_SOURCES) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(TEST_SOURCES) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore -framework AppKit -framework WebKit
