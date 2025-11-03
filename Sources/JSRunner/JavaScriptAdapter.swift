import JavaScriptCore

/// Types that can register Swift functionality inside a `JSContext`.
public protocol JavaScriptAdapter {
    func register(in context: JSContext)
}
