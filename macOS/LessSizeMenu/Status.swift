import Foundation

struct Status: Decodable {
    enum Auto: String, Decodable { case on, off, unknown }
    let auto: Auto
    let active: Bool
    let lastSuccess: Success?

    private enum CodingKeys: String, CodingKey { case auto, active, lastSuccess }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        auto = try fields.decode(Auto.self, forKey: .auto)
        active = try fields.decode(Bool.self, forKey: .active)
        if try fields.decodeNil(forKey: .lastSuccess) { lastSuccess = nil }
        else { lastSuccess = try fields.decode(Success.self, forKey: .lastSuccess) }
    }

    static func parse(_ data: Data) -> Status? {
        try? JSONDecoder().decode(Self.self, from: data)
    }

    var icon: MenuIcon {
        if active { return .compressing }
        switch auto {
        case .on: return .idle
        case .off: return .disabled
        case .unknown: return .unknown
        }
    }
}

struct Success: Decodable {
    let name: String
    let beforeBytes: Int64
    let afterBytes: Int64
    let finishedAt: Date

    private enum CodingKeys: String, CodingKey { case name, beforeBytes, afterBytes, finishedAt }
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        name = try fields.decode(String.self, forKey: .name)
        beforeBytes = try fields.decode(Int64.self, forKey: .beforeBytes)
        afterBytes = try fields.decode(Int64.self, forKey: .afterBytes)
        let stamp = try fields.decode(String.self, forKey: .finishedAt)
        let format = ISO8601DateFormatter()
        let date = format.date(from: stamp) ?? {
            format.formatOptions.insert(.withFractionalSeconds)
            return format.date(from: stamp)
        }()
        guard !name.isEmpty, !name.contains("/"), !name.contains("\0"),
              afterBytes > 0, beforeBytes > afterBytes,
              stamp.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$"#,
                          options: .regularExpression) != nil, let date else {
            throw DecodingError.dataCorrupted(.init(codingPath: fields.codingPath, debugDescription: "Invalid success record"))
        }
        finishedAt = date
    }

    func lines(timeZone: TimeZone = .current) -> [String] {
        let number = NumberFormatter()
        number.locale = Locale(identifier: "ru_RU")
        number.maximumFractionDigits = 1
        func bytes(_ value: Int64) -> String {
            let units = ["Б", "КиБ", "МиБ", "ГиБ", "ТиБ", "ПиБ", "ЭиБ"]
            var size = Double(value), i = 0
            while size >= 1024 && i < units.count - 1 { size /= 1024; i += 1 }
            return (number.string(from: NSNumber(value: size)) ?? String(size)) + " " + units[i]
        }
        let date = DateFormatter()
        date.locale = Locale(identifier: "ru_RU")
        date.timeZone = timeZone
        date.dateFormat = "dd.MM.yyyy '·' HH:mm:ss"
        return [name, "\(bytes(beforeBytes)) → \(bytes(afterBytes))", date.string(from: finishedAt)]
    }
}

enum MenuIcon: String, CaseIterable {
    case idle = "LessSizeIdle"
    case compressing = "LessSizeCompressing"
    case disabled = "LessSizeDisabled"
    case unknown = "LessSizeUnknown"

    var label: String {
        switch self {
        case .idle: return "Ожидание записи"
        case .compressing: return "Сжатие идёт"
        case .disabled: return "Автосжатие не работает"
        case .unknown: return "Статус недоступен"
        }
    }
}
