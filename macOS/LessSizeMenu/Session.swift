import Foundation

// Session methods and reader callbacks run on the main thread.
final class Session {
    static let timeout: TimeInterval = 2
    static let interval: TimeInterval = 5

    enum Display {
        case loading, unavailable, snapshot(Status)
        var icon: MenuIcon {
            if case let .snapshot(status) = self { return status.icon }
            return .unknown
        }
        var lines: [String] {
            switch self {
            case .loading: return ["Загрузка…"]
            case .unavailable: return ["Статус недоступен"]
            case let .snapshot(status): return status.lastSuccess?.lines() ?? ["Пока нет результатов"]
            }
        }
    }

    private let read: (@escaping (Status?) -> Void) -> (() -> Void)
    private let display: (Display) -> Void
    private let interval: TimeInterval
    private let timeout: TimeInterval
    private var generation = 0
    private var cancel: (() -> Void)?
    private var poll: Timer?
    private var expiry: Timer?

    init(interval: TimeInterval = Session.interval, timeout: TimeInterval = Session.timeout,
         read: @escaping (@escaping (Status?) -> Void) -> (() -> Void),
         display: @escaping (Display) -> Void) {
        self.interval = interval
        self.timeout = timeout
        self.read = read
        self.display = display
    }

    func start() {
        guard poll == nil else { return }
        display(.loading)
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.refresh() }
        poll = timer
        RunLoop.main.add(timer, forMode: .common)
        refresh()
    }

    func refresh() {
        guard poll != nil, expiry == nil else { return }
        generation += 1
        let token = generation
        let deadline = DispatchTime.now() + timeout
        let timer = Timer(timeInterval: timeout, repeats: false) { [weak self] _ in
            self?.finish(nil, token: token, timedOut: true)
        }
        expiry = timer
        RunLoop.main.add(timer, forMode: .common)
        let action = read { [weak self] status in
            self?.finish(status, token: token, timedOut: DispatchTime.now() >= deadline)
        }
        if expiry != nil && token == generation { cancel = action }
    }

    private func finish(_ status: Status?, token: Int, timedOut: Bool) {
        guard token == generation, expiry != nil else { return }
        generation += 1
        expiry?.invalidate(); expiry = nil
        if timedOut { cancel?() }
        cancel = nil
        display(timedOut ? .unavailable : status.map(Display.snapshot) ?? .unavailable)
    }

    func stop() {
        generation += 1
        poll?.invalidate(); poll = nil
        expiry?.invalidate(); expiry = nil
        cancel?(); cancel = nil
    }
}
