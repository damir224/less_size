import Foundation
import Darwin

struct Reader {
    let executable: URL
    private static let queue = DispatchQueue(label: "com.less-size.status-reader", qos: .userInitiated)

    @discardableResult
    func read(_ receive: @escaping (Status?) -> Void) -> (() -> Void) {
        let cancellation = Cancellation()
        Self.queue.async {
            let status = run(cancellation)
            RunLoop.main.perform(inModes: [.common]) { receive(status) }
        }
        return { cancellation.cancel() }
    }

    private func run(_ cancellation: Cancellation) -> Status? {
        guard !cancellation.cancelled else { return nil }
        let command = Process()
        command.executableURL = executable
        command.arguments = ["status"]
        command.standardInput = FileHandle.nullDevice
        command.standardError = FileHandle.nullDevice
        let output = Pipe()
        command.standardOutput = output
        let fd = output.fileHandleForReading.fileDescriptor
        guard fcntl(fd, F_SETFL, O_NONBLOCK) != -1 else { return nil }
        do { try command.run() } catch { return nil }
        defer {
            if command.isRunning { _ = kill(command.processIdentifier, SIGKILL) }
            command.waitUntilExit()
        }
        let deadline = DispatchTime.now() + Session.timeout
        var data = Data(), buffer = [UInt8](repeating: 0, count: 4096)
        while !cancellation.cancelled, DispatchTime.now() < deadline {
            let count = Darwin.read(fd, &buffer, buffer.count)
            if count > 0 {
                guard data.count + count <= 65_536 else { return nil }
                data.append(contentsOf: buffer.prefix(count))
            } else if count == 0 && !command.isRunning {
                guard command.terminationReason == .exit, command.terminationStatus == 0 else { return nil }
                return Status.parse(data)
            } else if count == 0 || errno == EAGAIN || errno == EINTR {
                Thread.sleep(forTimeInterval: 0.01)
            } else { return nil }
        }
        return nil
    }
}

private final class Cancellation {
    private let lock = NSLock()
    private var value = false
    var cancelled: Bool { lock.lock(); defer { lock.unlock() }; return value }
    func cancel() { lock.lock(); value = true; lock.unlock() }
}
