import Foundation

enum LocaleCode: String, CaseIterable, Identifiable {
    case en, es, pt
    var id: String { rawValue }
}

enum ThemeChoice: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
}

enum Copy {
    private static let catalogs: [String: [String: String]] = load("Copy")
    private static let errors: [String: String] = {
        let raw: HttpErrorFile = loadFile("HttpErrors")
        return raw.messages
    }()
    static let contract: ContractMessages = loadFile("ContractMessages")

    static func t(_ locale: LocaleCode, _ id: String, _ vars: [String: String] = [:]) -> String {
        var text = catalogs[locale.rawValue]?[id] ?? catalogs["en"]?[id] ?? id
        for (key, value) in vars {
            text = text.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return text
    }

    static func errorMessage(_ code: String) -> String {
        errors[code] ?? errors["internal_error"] ?? code
    }

    static func localeFromUser(_ value: String?) -> LocaleCode {
        switch value {
        case "ES": return .es
        case "PT": return .pt
        default: return .en
        }
    }

    static var draftLocales: Set<String> { ["es", "pt"] }

    private static func load(_ name: String) -> [String: [String: String]] {
        loadFile(name)
    }

    private static func loadFile<T: Decodable>(_ name: String) -> T {
        let urls = [
            Bundle.main.url(forResource: name, withExtension: "json"),
            Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "Resources"),
        ]
        guard let url = urls.compactMap({ $0 }).first,
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(T.self, from: data)
        else {
            fatalError("Missing \(name).json")
        }
        return decoded
    }
}

struct HttpErrorFile: Decodable {
    var codes: [String: String]
    var messages: [String: String]
}

struct ContractMessages: Decodable {
    var breakfastNote: [String: String]
    var sweatRateFormula: String
    var fixtureEngineVersion: String
    var connectionProviderOrder: [String]
    var connectionStatus: ConnectionStatusNames
    var dataProvider: DataProviderNames
}

struct ConnectionStatusNames: Decodable {
    var Connected: String
    var Disconnected: String
    var Revoked: String
}

struct DataProviderNames: Decodable {
    var TrainingPeaks: String
    var Garmin: String
    var Strava: String
}
