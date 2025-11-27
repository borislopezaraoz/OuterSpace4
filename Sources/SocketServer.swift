// SocketServer.swift
// Lightweight UNIX domain socket server that delegates message handling.

import Foundation
import Darwin

/// Accepts local UNIX socket connections and delegates payload handling.
final class SocketServer {
    typealias MessageHandler = (Data) -> Data?

    private let queue = DispatchQueue(label: "OuterSpace.SocketServer")
    private let log = Logger(context: "SocketServer")

    private var listenFD: Int32 = -1
    private var source: DispatchSourceRead?
    private var handler: MessageHandler?
    private var path: String = ""

    static let shared = SocketServer()
    private init() {}

    /// Starts listening on the configured path.
    func start(path: String, handler: @escaping MessageHandler) throws {
        self.handler = handler
        self.path = path
        listenFD = try openSocket()
        let source = DispatchSource.makeReadSource(fileDescriptor: listenFD, queue: queue)
        source.setEventHandler { [weak self] in
            self?.acceptConnections()
        }
        source.setCancelHandler { [weak self] in
            guard let self else { return }
            if listenFD >= 0 {
                close(listenFD)
                listenFD = -1
            }
            unlink(path)
        }
        self.source = source
        source.resume()
        log.info("Listening on \(path)")
    }

    /// Stops accepting new connections and closes the socket.
    func stop() {
        guard let source else { return }
        log.info("Stopping socket server")
        source.cancel()
        self.source = nil
    }

    // MARK: - Socket plumbing

    private func openSocket() throws -> Int32 {
        let socketDescriptor = socket(AF_UNIX, SOCK_STREAM, 0)
        guard socketDescriptor >= 0 else {
            throw UnixSocketError.operationFailed("socket", errnoDescription())
        }

        unlink(path)

        var address = sockaddr_un()
        address.sun_len = UInt8(MemoryLayout.size(ofValue: address))
        address.sun_family = sa_family_t(AF_UNIX)

        try encodePath(into: &address, path: path)
        let length = socklen_t(MemoryLayout.size(ofValue: address))
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { pointer in
                bind(socketDescriptor, pointer, length)
            }
        }
        guard result == 0 else {
            let reason = errnoDescription()
            close(socketDescriptor)
            throw UnixSocketError.operationFailed("bind", reason)
        }

        guard listen(socketDescriptor, SOMAXCONN) == 0 else {
            let reason = errnoDescription()
            close(socketDescriptor)
            throw UnixSocketError.operationFailed("listen", reason)
        }

        return socketDescriptor
    }

    private func acceptConnections() {
        while true {
            var storage = sockaddr_storage()
            var length = socklen_t(MemoryLayout<sockaddr_storage>.size)
            let clientDescriptor = withUnsafeMutablePointer(to: &storage) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { pointer in
                    accept(listenFD, pointer, &length)
                }
            }

            if clientDescriptor == -1 {
                if errno == EAGAIN || errno == EWOULDBLOCK {
                    break
                } else {
                    log.warn("accept failed: \(errnoDescription())")
                    continue
                }
            }

            handleClient(descriptor: clientDescriptor)
        }
    }

    private func handleClient(descriptor: Int32) {
        defer { close(descriptor) }

        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)

        while true {
            let bytesRead = buffer.withUnsafeMutableBytes { ptr -> Int in
                guard let base = ptr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return -1 }
                return read(descriptor, base, ptr.count)
            }

            if bytesRead > 0 {
                data.append(buffer, count: bytesRead)
            } else if bytesRead == 0 {
                break
            } else if errno == EINTR {
                continue
            } else if errno == EAGAIN || errno == EWOULDBLOCK {
                continue
            } else {
                log.warn("read failed: \(errnoDescription())")
                return
            }
        }

        guard !data.isEmpty else { return }

        guard let handler else { return }

        if let response = handler(data) {
            writeResponse(response, to: descriptor)
        }
    }

    private func writeResponse(_ data: Data, to descriptor: Int32) {
        data.withUnsafeBytes { ptr in
            guard let base = ptr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
            var remaining = ptr.count
            var offset = 0
            while remaining > 0 {
                let written = write(descriptor, base.advanced(by: offset), remaining)
                if written == -1 {
                    if errno == EPIPE {
                        log.warn("client disconnected before response")
                    } else {
                        log.warn("write failed: \(errnoDescription())")
                    }
                    break
                }
                remaining -= written
                offset += written
            }
        }
    }

    private func encodePath(into address: inout sockaddr_un, path: String) throws {
        let maxLength = MemoryLayout.size(ofValue: address.sun_path)
        let utf8Count = path.utf8.count
        guard utf8Count < maxLength else {
            throw UnixSocketError.pathTooLong(path)
        }

        path.withCString { cString in
            withUnsafeMutablePointer(to: &address.sun_path) { ptr in
                let buffer = UnsafeMutableRawPointer(ptr).assumingMemoryBound(to: CChar.self)
                memset(buffer, 0, maxLength)
                strncpy(buffer, cString, maxLength - 1)
            }
        }
    }

    private func errnoDescription() -> String {
        String(cString: strerror(errno))
    }
}

private enum UnixSocketError: LocalizedError {
    case operationFailed(String, String)
    case pathTooLong(String)

    var errorDescription: String? {
        switch self {
        case let .operationFailed(step, reason):
            return "\(step) failed: \(reason)"
        case let .pathTooLong(path):
            return "Socket path is too long: \(path)"
        }
    }
}
