import Foundation

@main
struct Checks {
    static func spin(_ seconds: TimeInterval) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
    static func main() throws {
        func parse(_ text: String) -> Status? { Status.parse(Data(text.utf8)) }
        let success = #"{"name":"Урок: обзор.mp4","beforeBytes":891289600,"afterBytes":125829120,"finishedAt":"2026-12-17T14:32:00+03:00"}"#
        func fixture(_ auto: String, _ active: Bool, _ last: String = "null") -> String {
            "{\"auto\":\"\(auto)\",\"active\":\(active),\"lastSuccess\":\(last)}"
        }
        for (auto, expected) in [("on", MenuIcon.idle), ("off", .disabled), ("unknown", .unknown)] {
            precondition(parse(fixture(auto, false))?.icon == expected)
            precondition(parse(fixture(auto, true))?.icon == .compressing)
        }
        let status = parse(fixture("off", true, success))!
        precondition(status.lastSuccess!.lines(timeZone: TimeZone(secondsFromGMT: 10_800)!) ==
                     ["Урок: обзор.mp4", "850 МиБ → 120 МиБ", "17.12.2026 · 14:32:00"])
        precondition(Session.Display.snapshot(parse(fixture("on", false))!).lines == ["Пока нет результатов"])
        for bad in ["{}", #"{"auto":"on","active":false}"#, fixture("bad", false),
                    fixture("on", true, success.replacingOccurrences(of: "125829120", with: "891289600")),
                    fixture("on", true, success.replacingOccurrences(of: "14:32:00+03:00", with: "14:32:00")),
                    fixture("on", true, success.replacingOccurrences(of: "Урок:", with: "/Урок:"))] {
            precondition(parse(bad) == nil)
        }

        var requests: [(Status?) -> Void] = [], cancellations = 0, icons: [MenuIcon] = []
        let session = Session(interval: 0.12, timeout: 0.06, read: { requests.append($0); return { cancellations += 1 } }) {
            icons.append($0.icon)
        }
        session.start(); session.refresh(); precondition(requests.count == 1)
        requests[0](parse(fixture("on", false))); precondition(icons.last == .idle)
        spin(0.15); precondition(requests.count == 2)
        spin(0.055); precondition(icons.last == .unknown && cancellations == 1)
        requests[1](status); precondition(icons.last == .unknown)
        spin(0.06); precondition(requests.count == 3)
        requests[2](status); precondition(icons.last == .compressing)
        session.stop(); spin(0.15); precondition(requests.count == 3)

        let dir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let tool = dir.appendingPathComponent("fake-status")
        let response = dir.appendingPathComponent("response.json")
        try fixture("off", false).write(to: response, atomically: true, encoding: .utf8)
        func source(_ body: String) throws {
            try ("#!/bin/sh\n[ \"$#:$*\" = \"1:status\" ] || exit 99\n" + body + "\n").write(to: tool, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: tool.path)
        }
        var result: Status?, returned = false
        let reader = Reader(executable: tool)
        func awaitRead(expected: MenuIcon?, maxTime: TimeInterval = 3) {
            returned = false
            let start = ProcessInfo.processInfo.systemUptime
            reader.read { result = $0; returned = true }
            while !returned && ProcessInfo.processInfo.systemUptime - start < maxTime { spin(0.02) }
            precondition(returned && result?.icon == expected)
        }
        try source("cat response.json"); awaitRead(expected: .disabled)
        try source("cat response.json; exit 9"); awaitRead(expected: nil)
        try source("exec sleep 10"); awaitRead(expected: nil)
        try source("cat response.json"); awaitRead(expected: .disabled)
        print("Status, formatting, polling, cancellation and subprocess checks passed")
    }
}
