import Combine
import Foundation

/// Each subscription owns exactly one timer. A nil interval stops it.
enum RefreshScheduler {
    static func schedule<P: Publisher>(_ intervals: P, onStop: @escaping () -> Void = {},
                                       perform: @escaping () -> Void) -> AnyCancellable where P.Output == Int?, P.Failure == Never
    {
        intervals.removeDuplicates()
            .map { interval -> AnyPublisher<Bool, Never> in
                guard let interval = interval else { return Just(false).eraseToAnyPublisher() }
                return Timer.publish(every: Double(max(interval, 1)), on: .main, in: .common)
                    .autoconnect()
                    .map { _ in true }
                    .prepend(true)
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .sink { running in
                if running { perform() } else { onStop() }
            }
    }
}
