import Foundation

/// Example service used by `TemplateAdapter` to show how Swift functionality
/// can be kept separate from adapter glue code.
public final class TemplateService {
    public init() {}

    public func example() -> String {
        "Hello from TemplateService.example()"
    }
}
