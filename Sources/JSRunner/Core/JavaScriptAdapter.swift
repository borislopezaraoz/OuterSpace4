// JavaScriptAdapter.swift
// Defines the minimal protocol used by Swift modules that bridge into JS contexts.

import JavaScriptCore

/// Protocol adopted by every Swift-to-JavaScript bridge.
/// Each adapter receives a `JSContext` and is responsible for exposing the
/// objects, functions, or globals that JavaScript should see.
/// Keeping adapters small and focused makes it trivial to add new features:
/// copy an existing adapter file, change the namespace, and wire up your API.
public protocol JavaScriptAdapter {
    func register(in context: JSContext)
}
