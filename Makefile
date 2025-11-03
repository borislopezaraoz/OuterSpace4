# Helper targets for building, testing, and running the JS runner CLI.
SWIFT_SOURCES := $(shell find Sources -path 'Sources/RunJS' -prune -o -name '*.swift' -print | sort)
SWIFT_MAIN := Sources/RunJS/main.swift
BUILD_DIR := build
BIN := $(BUILD_DIR)/runjs
TEST_BIN := $(BUILD_DIR)/jsrunner-examples

.PHONY: compile test run clean

compile: $(BIN)

$(BIN): $(SWIFT_SOURCES) $(SWIFT_MAIN)
	@mkdir -p $(BUILD_DIR)
	swiftc $(SWIFT_MAIN) $(SWIFT_SOURCES) -o $(BIN) -framework JavaScriptCore

test: $(TEST_BIN)
	$(TEST_BIN)

$(TEST_BIN): Tests/JSRunnerExamples.swift $(SWIFT_SOURCES)
	@mkdir -p $(BUILD_DIR)
	swiftc Tests/JSRunnerExamples.swift $(SWIFT_SOURCES) -o $(TEST_BIN) -framework JavaScriptCore

run: compile
	$(BIN) $(ARGS)

clean:
	rm -rf $(BUILD_DIR)
