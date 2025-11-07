// JavaScriptAdapter.swift
// Defines the minimal protocol used by Swift modules that bridge into JS contexts.

import JavaScriptCore

// MARK: - JavaScriptAdapter

/// Protocol adopted by every Swift-to-JavaScript bridge.
/// Each adapter receives a `JSContext` and is responsible for exposing the objects, functions, or
/// globals that JavaScript should see.
public protocol JavaScriptAdapter {
    func register(in context: JSContext)
}
