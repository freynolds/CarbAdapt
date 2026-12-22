import Foundation
import SwiftUI

enum LoadState<T> {
    case idle
    case loading
    case ready(T)
    case error(String)
}

@MainActor
@Observable
final class AppModel {
    var ready = false
    var token: String?
    var athleteId: String?
    var athletes: [DevAthleteDTO] = []
    var me: MeResponse?
    var locale: LocaleCode = .en
    var theme: ThemeChoice = .system
    var paths: [TabID: [Route]] = [:]
    var signedOutPath: [Route] = []
    var tab: TabID = .home

    var path: [Route] {
        get { token == nil ? signedOutPath : (paths[tab] ?? []) }
        set {
            if token == nil { signedOutPath = newValue }
            else { paths[tab] = newValue }
        }
    }

    var hidesTabBar: Bool {
        switch path.last {
        case .onboarding, .onboardingMode, .signup, .login, .magic, .callback, .report:
            return true
        default:
            return false
        }
    }

    private let tokenKey = "carbadapt.token"
    private let athleteKey = "carbadapt.athlete"
    private let localeKey = "carbadapt.locale"
    private let themeKey = "carbadapt.theme"

    func t(_ id: String, _ vars: [String: String] = [:]) -> String {
        Copy.t(locale, id, vars)
    }

    func boot() async {
        if let stored = UserDefaults.standard.string(forKey: themeKey), let value = ThemeChoice(rawValue: stored) {
            theme = value
        }
        if let stored = UserDefaults.standard.string(forKey: localeKey), let value = LocaleCode(rawValue: stored) {
            locale = value
        }
        token = UserDefaults.standard.string(forKey: tokenKey)
        athleteId = UserDefaults.standard.string(forKey: athleteKey)
        ready = true
        do {
            let list: DevAthleteList = try await ApiClient.send("/dev/athletes")
            athletes = list.athletes
        } catch {
            athletes = []
        }
        await refreshMe()
    }

    func refreshMe() async {
        guard let token else {
            me = nil
            return
        }
        do {
            let body: MeResponse = try await ApiClient.send("/me", token: token)
            me = body
            if UserDefaults.standard.string(forKey: localeKey) == nil {
                locale = Copy.localeFromUser(body.user.locale)
            }
            if UserDefaults.standard.string(forKey: themeKey) == nil {
                theme = body.user.theme == "LIGHT" ? .light : body.user.theme == "DARK" ? .dark : .system
            }
        } catch let error as ApiError where error.code == "unauthorized" || error.code == "session_expired" {
            logout()
        } catch {
            me = nil
        }
    }

    func login(_ nextAthleteId: String) async throws {
        let body: DevLoginResponse = try await ApiClient.send(
            "/dev/login-as",
            method: "POST",
            body: LoginBody(athleteId: nextAthleteId)
        )
        UserDefaults.standard.set(body.token, forKey: tokenKey)
        UserDefaults.standard.set(body.user.id, forKey: athleteKey)
        token = body.token
        athleteId = body.user.id
        signedOutPath = []
        if UserDefaults.standard.string(forKey: localeKey) == nil {
            locale = Copy.localeFromUser(body.user.locale)
        }
        await refreshMe()
    }

    func logout() {
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: athleteKey)
        token = nil
        athleteId = nil
        me = nil
        signedOutPath = []
        paths = [:]
        tab = .home
    }

    func setLocale(_ next: LocaleCode) {
        locale = next
        UserDefaults.standard.set(next.rawValue, forKey: localeKey)
    }

    func setTheme(_ next: ThemeChoice) {
        theme = next
        UserDefaults.standard.set(next.rawValue, forKey: themeKey)
    }

    func go(_ route: Route) {
        var next = path
        next.append(route)
        path = next
    }

    func pop() {
        var next = path
        if !next.isEmpty { next.removeLast() }
        path = next
    }

    func popToRoot() {
        path = []
    }

    func pathBinding(for tab: TabID) -> Binding<[Route]> {
        Binding(
            get: { self.paths[tab] ?? [] },
            set: { self.paths[tab] = $0 }
        )
    }

    var signedOutPathBinding: Binding<[Route]> {
        Binding(
            get: { self.signedOutPath },
            set: { self.signedOutPath = $0 }
        )
    }

    func open(_ route: Route) {
        if token == nil {
            signedOutPath = [route]
            return
        }
        tab = .home
        paths[.home] = [route]
    }

    var zone: String { me?.user.timezone ?? "UTC" }
}

enum TabID: String, CaseIterable, Hashable {
    case home, calendar, progress, profile
}

enum Route: Hashable {
    case onboarding(String)
    case onboardingMode
    case signup
    case login
    case magic
    case callback(String)
    case report
    case calendarNew
    case workout(String)
    case questionnaire(String)
    case celebration(String)
    case account
    case modePlan
    case estimate
    case physical
    case gear
    case gearNew
    case gearDetail(String)
    case calibrate(String)
    case products
    case productNew
    case product(String)
    case connections
    case subscription
    case sweat(String)
    case raceNew
    case raceEdit(String)
    case strategy(String)
    case loading(String, String)
    case breakfast(String)
    case recovery(String, String)
}
