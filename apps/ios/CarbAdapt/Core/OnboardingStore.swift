import Foundation

struct OnboardingAnswers: Codable, Equatable {
    var sport: String?
    var goal: String?
    var raceDate: String = ""
    var distance: String = ""
    var hours: String = ""
    var longest: String = ""
    var weight: String = ""
    var effort: String?
    var ftp: String = ""
    var maxHr: String = ""
    var carbKnown: String?
    var carbs: String = ""
    var carbHours: String = ""
    var gels: String = "2"
    var bottles: String = "1"
    var iso: Bool = true
    var fuels: [String] = []
    var sweat: String?
    var gut: [String] = []
    var mode: String?
    var brief: String?
}

enum OnboardingStore {
    private static let key = "carbadapt.onboarding"

    static func read() -> OnboardingAnswers {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(OnboardingAnswers.self, from: data)
        else { return OnboardingAnswers() }
        return value
    }

    static func save(_ patch: (inout OnboardingAnswers) -> Void) -> OnboardingAnswers {
        var next = read()
        patch(&next)
        if let data = try? JSONEncoder().encode(next) {
            UserDefaults.standard.set(data, forKey: key)
        }
        return next
    }

    /// Rough onboarding estimate printed in the design: gels × 25 g + bottles × 45 g.
    static func roughCarbsPerHour(_ answers: OnboardingAnswers) -> Double? {
        if answers.carbKnown == "hour" {
            let value = Double(answers.carbs)
            return (value?.isFinite == true && answers.carbs != "") ? value : nil
        }
        if answers.carbKnown == "total" {
            guard let total = Double(answers.carbs), let hours = Double(answers.carbHours), hours > 0 else { return nil }
            return (total / hours).rounded()
        }
        if answers.carbKnown == "unknown" {
            guard let gels = Double(answers.gels), let bottles = Double(answers.bottles) else { return nil }
            return gels * 25 + bottles * 45
        }
        return nil
    }
}
