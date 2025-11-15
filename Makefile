BUILD_DIR      := build
HUD_MAIN       := Sources/HUD/main.swift
HUD_BIN        := $(BUILD_DIR)/hud
HUD_JS         := $(PWD)/Resources/HUD/OuterSpace.js
RUN_ENV        := HUD_OUTERSPACE_JS=$(HUD_JS)
COMMON_SOURCES := $(shell find Sources -type f -name '*.swift' ! -path '*/main.swift' | sort)
JSRUNNER_MAIN  := Sources/JSRunner/main.swift
JSRUNNER_BIN   := $(BUILD_DIR)/jsrunner
POD_MAIN       := Sources/Pod/main.swift
POD_BIN        := $(BUILD_DIR)/pod-runner
TEST_SOURCES   := $(shell find Tests -type f -name '*.swift' | sort)
TEST_BIN       := $(BUILD_DIR)/tests

# USER FACING TARGETS

.PHONY: jsrunner pod hud test jsrunner-examples pods-examples hud-examples clean

# Build the JSRunner command-line tool
jsrunner: $(JSRUNNER_BIN)

# Build the Pod runner
pod: $(POD_BIN)

# Build the HUD runner
hud: $(HUD_BIN)

# Build and run the full Swift test suite
test: $(TEST_BIN)
	@$(RUN_ENV) $(TEST_BIN)

# Run both JSRunner example scripts (sync + async)
jsrunner-examples: $(JSRUNNER_BIN)
	@$(JSRUNNER_BIN) Examples/JSRunner/sync_example.js
	@$(JSRUNNER_BIN) Examples/JSRunner/async_example.js

# Run the Windows pod example
pods-examples: $(POD_BIN)
	@$(RUN_ENV) $(POD_BIN)

# Run the sample HUD example
hud-examples: $(HUD_BIN)
	@$(RUN_ENV) $(HUD_BIN)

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

$(HUD_BIN): $(COMMON_SOURCES) $(HUD_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(HUD_MAIN) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore -framework AppKit -framework WebKit

$(TEST_BIN): $(COMMON_SOURCES) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	@swiftc -parse-as-library $(TEST_SOURCES) $(COMMON_SOURCES) -o $@ -framework JavaScriptCore -framework AppKit -framework WebKit
