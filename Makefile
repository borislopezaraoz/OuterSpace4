BUILD_DIR      := build
HUD_MAIN       := Sources/HUD/main.swift
HUD_BIN        := $(BUILD_DIR)/hud
COMMON_SOURCES := $(shell find Sources -type f -name '*.swift' ! -path '*/main.swift' | sort)
TEST_SOURCES   := $(shell find Tests -type f -name '*.swift' | sort)
TEST_BIN       := $(BUILD_DIR)/tests
PODS_HOME      := $(PWD)/Pods
RUN_ENV        := OUTERSPACE_HOME=$(PODS_HOME)

# USER FACING TARGETS

.PHONY: hud test hud-examples clean

# Build the HUD runner
hud: $(HUD_BIN)

# Build and run the full Swift test suite
test: $(TEST_BIN)
	@$(RUN_ENV) $(TEST_BIN)

# Run the sample HUD example
hud-examples: $(HUD_BIN)
	@$(RUN_ENV) $(HUD_BIN)

# Remove all build artefacts
clean:
	@rm -rf $(BUILD_DIR)

# INTERNAL TARGETS

$(HUD_BIN): $(COMMON_SOURCES) $(HUD_MAIN)
	@mkdir -p $(BUILD_DIR)
	@swiftc $(HUD_MAIN) $(COMMON_SOURCES) -o $@ -framework AppKit -framework WebKit

$(TEST_BIN): $(COMMON_SOURCES) $(TEST_SOURCES)
	@mkdir -p $(BUILD_DIR)
	@swiftc -parse-as-library $(TEST_SOURCES) $(COMMON_SOURCES) -o $@ -framework AppKit -framework WebKit
