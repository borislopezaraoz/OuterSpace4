import Foundation

/// Demonstrates running multiple pieces of work in parallel and reporting back
/// once everything is finished. Copy this when you need to coordinate slow jobs.
public final class AsyncTemplateService {
    public typealias Worker = (_ input: String, _ completion: @escaping (Result<String, Error>) -> Void) -> Void

    private let worker: Worker
    private let dispatchQueue: DispatchQueue

    public init(queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated),
                worker: Worker? = nil) {
        self.dispatchQueue = queue
        if let worker = worker {
            self.worker = worker
        } else {
            self.worker = { input, completion in
                queue.asyncAfter(deadline: .now() + 0.05) {
                    completion(.success("processed \(input)"))
                }
            }
        }
    }

    public func runAll(_ inputs: [String],
                       completion: @escaping (Result<[String], Error>) -> Void) {
        guard !inputs.isEmpty else {
            completion(.success([]))
            return
        }

        let group = DispatchGroup()
        var results = Array(repeating: "", count: inputs.count)
        var firstError: Error?
        let lock = NSLock()

        for (index, input) in inputs.enumerated() {
            group.enter()
            worker(input) { result in
                lock.lock()
                switch result {
                case .success(let value):
                    results[index] = value
                case .failure(let error):
                    if firstError == nil {
                        firstError = error
                    }
                }
                lock.unlock()
                group.leave()
            }
        }

        group.notify(queue: dispatchQueue) {
            if let error = firstError {
                completion(.failure(error))
            } else {
                completion(.success(results))
            }
        }
    }
}
