import Foundation

/// Main-thread owner. Keep at most one pending refresh, even when a volume or driver stalls.
final class SamplingQueue {
    private let queue: DispatchQueue
    private var running = false
    private var pending: (() -> Void)?
    private var generation = 0

    init(_ label: String) {
        queue = DispatchQueue(label: label, qos: .utility)
    }

    func run<Value>(_ read: @escaping () -> Value, publish: @escaping (Value) -> Void) {
        if running {
            pending = { [weak self] in self?.run(read, publish: publish) }
            return
        }
        running = true
        queue.async { [self, generation] in
            let value = read()
            Self.deliver {
                if generation == self.generation { publish(value) }
                self.running = false
                let next = self.pending
                self.pending = nil
                next?()
            }
        }
    }

    // Publish independent sensor and network samples together, so AppKit snapshots the status item once.
    private static var deliveries = [() -> Void]()

    static func deliver(_ action: @escaping () -> Void) {
        DispatchQueue.main.async {
            deliveries.append(action)
            guard deliveries.count == 1 else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(16)) {
                let batch = deliveries
                deliveries.removeAll()
                for deliver in batch { deliver() }
            }
        }
    }

    func stop() {
        generation += 1
        pending = nil
    }

    func finish(_ close: () -> Void) {
        stop()
        queue.sync(execute: close)
    }
}
