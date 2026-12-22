import SwiftUI

struct SignupScreen: View {
    @Environment(AppModel.self) private var model
    @State private var busy = false
    var body: some View {
        Screen(title: model.t("auth.sign"), kicker: model.t("auth.kicker"), back: true) {
            PreviewNote()
            NoteCard {
                Text(model.t("auth.whyNo")).font(Typeface.body(15, weight: .bold))
                Text(model.t("auth.whyNoHelp"))
            }
            PrimaryButton(title: model.t("auth.garmin"), disabled: busy) { Task { await enter(next: .onboarding("briefing")) } }
            GhostButton(title: model.t("auth.strava")) { Task { await enter(next: .onboarding("briefing")) } }
            GhostButton(title: model.t("auth.tp")) { Task { await enter(next: .onboarding("briefing")) } }
            Text(model.t("auth.tpHelp")).font(Typeface.body(13))
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("auth.whyBody"))
            }
            Button(model.t("auth.magic")) { model.go(.magic) }
            Button(model.t("auth.login")) { model.go(.login) }
        }
    }

    private func enter(next: Route) async {
        let id = model.athleteId ?? model.athletes.first?.athleteId
        guard let id else { return }
        busy = true
        defer { busy = false }
        try? await model.login(id)
        model.tab = .home
        model.popToRoot()
        model.go(next)
    }
}

struct LoginScreen: View {
    @Environment(AppModel.self) private var model
    @State private var busy = false
    var body: some View {
        Screen(title: model.t("auth.sign"), kicker: model.t("auth.login"), back: true) {
            PreviewNote()
            Text(model.t("auth.whyNoHelp")).font(Typeface.body(13))
            PrimaryButton(title: model.t("auth.garmin"), disabled: busy) { Task { await enter() } }
            GhostButton(title: model.t("auth.strava")) { Task { await enter() } }
            Button(model.t("auth.magic")) { model.go(.magic) }
            Button(model.t("on.start")) { model.go(.signup) }
        }
    }

    private func enter() async {
        let id = model.athleteId ?? model.athletes.first?.athleteId
        guard let id else { return }
        busy = true
        defer { busy = false }
        try? await model.login(id)
        model.popToRoot()
        model.tab = .home
    }
}

struct MagicScreen: View {
    @Environment(AppModel.self) private var model
    @State private var email = ""
    @State private var sent = false
    var body: some View {
        Screen(title: model.t("auth.magic"), kicker: model.t("auth.magic"), back: true) {
            PreviewNote()
            Text(model.t("auth.magicHelp")).font(Typeface.body(13))
            Field(label: model.t("acct.email"), value: $email, keyboard: .emailAddress)
            PrimaryButton(title: model.t("auth.send")) { sent = true }
            if sent { NoteCard { Text(model.t("auth.sent")) } }
        }
    }
}

struct CallbackScreen: View {
    @Environment(AppModel.self) private var model
    var provider: String
    var body: some View {
        let name: String = {
            switch provider.uppercased() {
            case Copy.contract.dataProvider.Garmin: return model.t("conn.GARMIN")
            case Copy.contract.dataProvider.Strava: return model.t("conn.STRAVA")
            case Copy.contract.dataProvider.TrainingPeaks: return model.t("conn.TRAININGPEAKS")
            default: return provider
            }
        }()
        Screen(title: model.t("auth.login"), kicker: name, back: true) {
            PreviewNote()
            Text(model.t("auth.callback"))
            PrimaryButton(title: model.t("auth.login")) { model.go(.login) }
        }
    }
}

struct ReportScreen: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let answers = OnboardingStore.read()
        let gh = OnboardingStore.roughCarbsPerHour(answers)
        let ghLabel = gh.map { Format.number($0, locale: model.locale) } ?? "—"
        let fuel = answers.mode == "FUEL_MY_WORKOUTS"
        Screen(title: model.t("rep.title"), kicker: model.t("rep.kicker")) {
            PreviewNote()
            Text(model.t("rep.from")).font(Typeface.body(13))
            Text(model.t("rep.week")).font(Typeface.mono(11))
            BigStats(items: [
                (answers.hours.isEmpty ? "—" : answers.hours, model.t("rep.hours")),
                ("—", model.t("rep.kcal")),
                (ghLabel, model.t("rep.carbs")),
            ])
            Text(model.t("rep.vs")).font(Typeface.mono(11))
            BigStats(items: [
                (ghLabel, model.t("rep.you")),
                ("—", model.t("rep.recommended")),
            ])
            if fuel {
                Text(model.t("rep.fuel")).font(Typeface.mono(11))
                Text("\(ghLabel) \(model.t("rep.perHour"))")
                Text(model.t("rep.rest")).font(Typeface.body(13))
                Text(model.t("rep.brief")).font(Typeface.body(13))
            } else {
                Text(model.t("rep.gut")).font(Typeface.mono(11))
                BigStats(items: [
                    (ghLabel, model.t("rep.now")),
                    ("—", model.t("rep.target")),
                ])
                Text(model.t("rep.gap", ["gap": "—"])).font(Typeface.body(13))
            }
            PrimaryButton(title: fuel ? model.t("rep.open") : model.t("rep.next")) {
                model.popToRoot()
                model.tab = .home
            }
        }
    }
}
