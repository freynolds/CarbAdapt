import Foundation

enum Format {
    static func intl(_ locale: LocaleCode) -> Locale {
        switch locale {
        case .es: return Locale(identifier: "es")
        case .pt: return Locale(identifier: "pt")
        case .en: return Locale(identifier: "en_US")
        }
    }

    static func number(_ value: Double, locale: LocaleCode, digits: Int = 0) -> String {
        let formatter = NumberFormatter()
        formatter.locale = intl(locale)
        formatter.minimumFractionDigits = digits
        formatter.maximumFractionDigits = digits
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func number(_ value: Int, locale: LocaleCode) -> String {
        number(Double(value), locale: locale)
    }

    static func duration(_ minutes: Int?) -> String {
        guard let minutes else { return "—" }
        return "\(minutes / 60):\(String(format: "%02d", minutes % 60))"
    }

    static func day(_ isoDate: String, locale: LocaleCode, timeZone: String) -> String {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(secondsFromGMT: 0)
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: isoDate) else { return isoDate }
        let formatter = DateFormatter()
        formatter.locale = intl(locale)
        formatter.timeZone = TimeZone(identifier: timeZone) ?? .gmt
        formatter.setLocalizedDateFormatFromTemplate("EEEMMMd")
        return formatter.string(from: date)
    }

    static func clock(_ iso: String?, locale: LocaleCode, timeZone: String) -> String {
        guard let iso, let date = ISO8601DateFormatter.fractional.date(from: iso) ?? ISO8601DateFormatter().date(from: iso) else {
            return "—"
        }
        let formatter = DateFormatter()
        formatter.locale = intl(locale)
        formatter.timeZone = TimeZone(identifier: timeZone) ?? .gmt
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func todayKey(_ timeZone: String) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_CA")
        formatter.timeZone = TimeZone(identifier: timeZone) ?? .gmt
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    static func addDays(_ isoDate: String, _ days: Int) -> String {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(secondsFromGMT: 0)
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: isoDate),
              let next = Calendar(identifier: .gregorian).date(byAdding: .day, value: days, to: date)
        else { return isoDate }
        return parser.string(from: next)
    }
}

extension ISO8601DateFormatter {
    static let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}
