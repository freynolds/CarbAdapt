import SwiftUI

struct OnboardingScreen: View {
    var step: String
    var body: some View {
        switch step {
        case "welcome": WelcomeStep()
        case "sport": SportStep()
        case "weight": WeightStep()
        case "effort": EffortStep()
        case "carbs": CarbsStep()
        case "fuel": FuelStep()
        case "sweat": SweatOnboardingStep()
        case "gut": GutStep()
        case "briefing": BriefingStep()
        case "device": DeviceStep()
        default: UnknownStep()
        }
    }
}

struct WelcomeStep: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Screen(title: model.t("on.title"), kicker: model.t("on.kicker")) {
            Text(model.t("on.lead"))
            HStack(alignment: .firstTextBaseline) {
                Text("90").font(Typeface.display(40))
                Text(model.t("on.goal")).font(Typeface.body(18))
            }
            PrimaryButton(title: model.t("on.start")) { model.go(.onboarding("sport")) }
            GhostButton(title: model.t("auth.login")) { model.go(.login) }
        }
        .onAppear {
            if model.path.isEmpty { model.go(.onboarding("welcome")) }
        }
    }
}

struct SportStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    var body: some View {
        Screen(title: model.t("on.q1"), kicker: model.t("on.step", ["n": "1"]), back: true, lead: AnyView(QuestionDots(filled: 1))) {
            FlowPills(items: [("cycling", model.t("on.cycling")), ("running", model.t("on.running")), ("tri", model.t("on.tri"))], selected: answers.sport ?? "") { value in
                answers = OnboardingStore.save { $0.sport = value }
            }
            FlowPills(items: [("race", model.t("on.race")), ("general", model.t("on.general"))], selected: answers.goal ?? "") { value in
                answers = OnboardingStore.save { $0.goal = value }
            }
            if answers.goal == "race" {
                Field(label: model.t("on.raceDate"), value: Binding(get: { answers.raceDate }, set: { value in answers = OnboardingStore.save { $0.raceDate = value } }))
                Field(label: model.t("on.distance"), value: Binding(get: { answers.distance }, set: { value in answers = OnboardingStore.save { $0.distance = value } }))
            }
            Field(label: model.t("on.hours"), value: Binding(get: { answers.hours }, set: { value in answers = OnboardingStore.save { $0.hours = value } }), keyboard: .decimalPad)
            Field(label: model.t("on.longest"), value: Binding(get: { answers.longest }, set: { value in answers = OnboardingStore.save { $0.longest = value } }))
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(answers.goal == "general" ? model.t("on.why1b") : model.t("on.why1"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("weight")) }
        }
    }
}

struct WeightStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    var body: some View {
        Screen(title: model.t("on.q2"), kicker: model.t("on.step", ["n": "2"]), back: true, lead: AnyView(QuestionDots(filled: 2))) {
            Field(label: "kg", value: Binding(get: { answers.weight }, set: { value in answers = OnboardingStore.save { $0.weight = value } }), keyboard: .decimalPad)
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("on.why2"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("effort")) }
        }
    }
}

struct EffortStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    var body: some View {
        Screen(title: model.t("on.q3"), kicker: model.t("on.step", ["n": "3"]), back: true, lead: AnyView(QuestionDots(filled: 3))) {
            FlowPills(items: [("power", model.t("on.power")), ("hr", model.t("on.hr")), ("unsure", model.t("on.unsure"))], selected: answers.effort ?? "") { value in
                answers = OnboardingStore.save { $0.effort = value }
            }
            if answers.effort == "power" {
                Field(label: model.t("on.ftp"), value: Binding(get: { answers.ftp }, set: { value in answers = OnboardingStore.save { $0.ftp = value } }), keyboard: .numberPad)
            }
            if answers.effort == "hr" {
                Field(label: model.t("on.maxHr"), value: Binding(get: { answers.maxHr }, set: { value in answers = OnboardingStore.save { $0.maxHr = value } }), keyboard: .numberPad)
            }
            Text(model.t("on.infer")).font(Typeface.body(13))
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("on.why3"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("carbs")) }
        }
    }
}

struct CarbsStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    var body: some View {
        let perHour = Double(answers.carbs)
        let hours = Double(answers.carbHours)
        let total = answers.carbKnown == "hour" && perHour != nil && hours != nil ? Int((perHour! * hours!).rounded()) : nil
        var unknown = answers
        unknown.carbKnown = "unknown"
        let rough = OnboardingStore.roughCarbsPerHour(unknown)
        return Screen(title: model.t("on.q4"), kicker: model.t("on.step", ["n": "4"]), back: true, lead: AnyView(QuestionDots(filled: 4))) {
            FlowPills(items: [("hour", model.t("on.perHour")), ("total", model.t("on.total")), ("unknown", model.t("on.dontKnow"))], selected: answers.carbKnown ?? "") { value in
                answers = OnboardingStore.save { $0.carbKnown = value }
            }
            if answers.carbKnown == "hour" || answers.carbKnown == "total" {
                Field(label: answers.carbKnown == "hour" ? model.t("on.perHour") : model.t("on.total"), value: Binding(get: { answers.carbs }, set: { value in answers = OnboardingStore.save { $0.carbs = value } }), keyboard: .decimalPad)
                Field(label: model.t("on.forHowLong"), value: Binding(get: { answers.carbHours }, set: { value in answers = OnboardingStore.save { $0.carbHours = value } }), keyboard: .decimalPad)
                if let total { Text(model.t("on.equals", ["grams": Format.number(total, locale: model.locale)])).font(Typeface.mono(14)) }
            }
            if answers.carbKnown == "unknown" {
                Text(model.t("on.usual"))
                Field(label: model.t("on.gelsPer"), value: Binding(get: { answers.gels }, set: { value in answers = OnboardingStore.save { $0.gels = value } }), keyboard: .decimalPad)
                Pill(title: model.t("on.isoYes"), selected: answers.iso) {
                    answers = OnboardingStore.save { $0.iso.toggle() }
                }
                Field(label: model.t("on.bottles"), value: Binding(get: { answers.bottles }, set: { value in answers = OnboardingStore.save { $0.bottles = value } }), keyboard: .decimalPad)
                Text(model.t("on.rough")).font(Typeface.mono(11))
                Text(model.t("on.roughMath", ["gels": answers.gels.isEmpty ? "0" : answers.gels, "bottles": answers.bottles.isEmpty ? "0" : answers.bottles])).font(Typeface.mono(14))
                if let rough { Text(Format.number(rough, locale: model.locale)).font(Typeface.display(32)) }
                NoteCard {
                    Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("on.why4b"))
                }
            } else {
                NoteCard {
                    Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("on.why4"))
                }
            }
            PrimaryButton(title: answers.carbKnown == "unknown" ? model.t("on.useEstimate") : model.t("common.continue")) {
                model.go(.onboarding("fuel"))
            }
        }
    }
}

struct FuelStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    private let fuels = [("gels", "on.gels"), ("drinks", "on.drinks"), ("fruit", "on.fruit"), ("syrup", "on.syrup"), ("solid", "on.solid"), ("salt", "on.salt"), ("caffeine", "on.caffeine")]
    var body: some View {
        Screen(title: model.t("on.q5"), kicker: model.t("on.step", ["n": "5"]), back: true, lead: AnyView(QuestionDots(filled: 5))) {
            PreviewNote()
            ForEach(fuels, id: \.0) { item in
                Pill(title: model.t(item.1), selected: answers.fuels.contains(item.0)) {
                    answers = OnboardingStore.save { next in
                        if next.fuels.contains(item.0) { next.fuels.removeAll { $0 == item.0 } }
                        else { next.fuels.append(item.0) }
                    }
                }
            }
            Text(model.t("on.scan"))
            Text(model.t("on.orEnter")).font(Typeface.body(13))
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("on.why5"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("sweat")) }
            GhostButton(title: model.t("on.skipGh")) { model.go(.onboarding("sweat")) }
        }
    }
}

struct SweatOnboardingStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    var body: some View {
        Screen(title: model.t("on.q6"), kicker: model.t("on.step", ["n": "6"]), back: true, lead: AnyView(QuestionDots(filled: 6))) {
            ChoiceRow(selected: answers.sweat == "estimate", action: { answers = OnboardingStore.save { $0.sweat = "estimate" } }) {
                VStack(alignment: .leading) {
                    Text(model.t("on.estimateSweat")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("on.estimateSweatHelp")).font(Typeface.body(13))
                }
            }
            ChoiceRow(selected: answers.sweat == "test", action: { answers = OnboardingStore.save { $0.sweat = "test" } }) {
                VStack(alignment: .leading) {
                    Text(model.t("on.doSweat")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("on.doSweatHelp")).font(Typeface.body(13))
                }
            }
            if answers.sweat == "estimate" {
                Card {
                    Text(model.t("on.yourEstimate", ["kg": answers.weight.isEmpty ? "—" : answers.weight])).font(Typeface.mono(11))
                    Text("—").font(Typeface.display(32))
                    Text(model.t("on.sodiumH")).font(Typeface.body(13))
                    Text(model.t("on.adjusts")).font(Typeface.body(13))
                }
            }
            if answers.sweat == "test" {
                NoteCard {
                    Text(model.t("on.good")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("on.goodBody"))
                }
            }
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("on.why6"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("gut")) }
        }
    }
}

struct GutStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    private let gut = [("bloat", "on.bloat"), ("nausea", "on.nausea"), ("cramps", "on.cramps"), ("reflux", "on.reflux"), ("diarrhea", "on.diarrhea")]
    var body: some View {
        Screen(title: model.t("on.q7"), kicker: model.t("on.step", ["n": "7"]), back: true, lead: AnyView(QuestionDots(filled: 7))) {
            ForEach(gut, id: \.0) { item in
                Pill(title: model.t(item.1), selected: answers.gut.contains(item.0)) {
                    answers = OnboardingStore.save { next in
                        if next.gut.contains(item.0) { next.gut.removeAll { $0 == item.0 } }
                        else { next.gut.append(item.0) }
                    }
                }
            }
            NoteCard {
                Text(model.t("on.why")).font(Typeface.body(15, weight: .bold))
                Text(model.t("on.why7"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.onboardingMode) }
        }
    }
}

struct ModeScreen: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Screen(title: model.t("mode.how"), back: true) {
            ChoiceRow(selected: false, action: {
                _ = OnboardingStore.save { $0.mode = "GUT_TRAINING" }
                model.go(.signup)
            }) {
                VStack(alignment: .leading) {
                    Text(model.t("mode.GUT_TRAINING")).font(Typeface.mono(11))
                    Text(model.t("mode.GUT_TRAINING")).font(Typeface.display(22))
                    Text(model.t("mode.gutCard"))
                }
            }
            ChoiceRow(selected: false, action: {
                _ = OnboardingStore.save { $0.mode = "FUEL_MY_WORKOUTS" }
                model.go(.signup)
            }) {
                VStack(alignment: .leading) {
                    Text(model.t("mode.FUEL_MY_WORKOUTS")).font(Typeface.mono(11))
                    Text(model.t("mode.FUEL_MY_WORKOUTS")).font(Typeface.display(22))
                    Text(model.t("mode.fuelCard"))
                }
            }
        }
    }
}

struct BriefingStep: View {
    @Environment(AppModel.self) private var model
    @State private var answers = OnboardingStore.read()
    @State private var allowed = false
    var body: some View {
        Screen(title: model.t("brief.title"), kicker: model.t("brief.kicker"), back: true) {
            PreviewNote()
            ChoiceRow(selected: answers.brief == "evening", action: { answers = OnboardingStore.save { $0.brief = "evening" } }) {
                Text(model.t("brief.evening"))
            }
            ChoiceRow(selected: answers.brief == "morning", action: { answers = OnboardingStore.save { $0.brief = "morning" } }) {
                Text(model.t("brief.morning"))
            }
            Card {
                Text(model.t("brief.sample")).font(Typeface.body(15, weight: .bold))
                Text(model.t("brief.sampleBody")).font(Typeface.body(13))
            }
            PrimaryButton(title: allowed ? model.t("common.done") : model.t("brief.allow")) { allowed = true }
            GhostButton(title: model.t("brief.notNow")) { model.go(.onboarding("device")) }
            if allowed {
                PrimaryButton(title: model.t("common.continue")) { model.go(.onboarding("device")) }
            }
        }
    }
}

struct DeviceStep: View {
    @Environment(AppModel.self) private var model
    @State private var code = ""
    @State private var paired = false
    var body: some View {
        Screen(title: model.t("dev.title"), kicker: model.t("dev.kicker"), back: true) {
            PreviewNote()
            Text(model.t("dev.step1")).font(Typeface.mono(11))
            Text(model.t("dev.step1Help")).font(Typeface.body(13))
            Text(model.t("dev.store"))
            Text(model.t("dev.step2")).font(Typeface.mono(11))
            Text(model.t("dev.found"))
            PrimaryButton(title: paired ? model.t("common.done") : model.t("dev.auto")) { paired = true }
            Field(label: model.t("dev.code"), value: $code)
            NoteCard {
                Text(model.t("dev.get")).font(Typeface.body(15, weight: .bold))
                Text(model.t("dev.getHelp"))
            }
            PrimaryButton(title: model.t("common.continue")) { model.go(.report) }
        }
    }
}

struct UnknownStep: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Screen(title: model.t("on.title")) {
            PrimaryButton(title: model.t("on.start")) { model.go(.onboarding("welcome")) }
        }
    }
}
