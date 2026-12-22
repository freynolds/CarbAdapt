import SwiftUI

struct RaceFormScreen: View {
    @Environment(AppModel.self) private var model
    var id: String?
    @State private var existing: LoadState<RaceResponse> = .idle
    @State private var name = ""
    @State private var date = ""
    @State private var duration = "5:30"
    @State private var distance = ""
    @State private var elevation = ""
    @State private var sport = "road"
    @State private var loading = "NONE"
    @State private var multi: Bool?
    @State private var stages = [("1", "", "07:00", "3:30")]
    @State private var aids = [("32", true, true, false)]
    @State private var editingAid: Int?

    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("race.add"), back: true) { NeedSignIn() } }
            else if id != nil, case .error(let code) = existing { Screen(title: model.t("race.edit"), back: true) { ErrorText(code: code) } }
            else if id != nil, case .ready = existing { form }
            else if id != nil { Screen(title: model.t("race.edit"), back: true) { LoadingText() } }
            else { form }
        }
        .task(id: id) {
            guard let id, let token = model.token else { return }
            existing = await load { try await ApiClient.send("/races/\(id)", token: token) }
        }
    }

    private var form: some View {
        let row: RaceDTO? = {
            if case .ready(let body) = existing { return body.race }
            return nil
        }()
        let showMulti = multi ?? (row?.isMultiStage ?? false)
        return Screen(title: id == nil ? model.t("race.add") : model.t("race.edit"), kicker: model.t("cal.race"), back: true) {
            PreviewNote()
            Field(label: model.t("race.name"), value: Binding(get: { name.isEmpty ? (row?.name ?? "") : name }, set: { name = $0 }))
            if !showMulti {
                Field(label: model.t("man.date"), value: Binding(get: { date.isEmpty ? (row?.date ?? "") : date }, set: { date = $0 }))
                Field(label: model.t("wk.duration"), value: $duration)
                Field(label: model.t("race.distance"), value: Binding(get: { distance.isEmpty ? (row?.distanceKm.map { String($0) } ?? "") : distance }, set: { distance = $0 }))
                Field(label: model.t("race.elevation"), value: Binding(get: { elevation.isEmpty ? (row?.elevationGainM.map(String.init) ?? "") : elevation }, set: { elevation = $0 }))
            }
            FlowPills(items: [("road", model.t("race.road")), ("gravel", model.t("race.gravel")), ("trail", model.t("race.trail"))], selected: sport) { sport = $0 }
            Text(model.t("race.loading")).font(Typeface.mono(11))
            FlowPills(items: [("NONE", model.t("race.none")), ("TWO_DAY", model.t("race.two")), ("ONE_DAY", model.t("race.one"))], selected: row?.carbLoading ?? loading) { loading = $0 }
            ChoiceRow(selected: showMulti, action: { multi = !showMulti }) {
                Text("\(model.t("race.multi")) \(showMulti ? "✓" : "")")
            }
            if showMulti {
                Text(model.t("race.stages")).font(Typeface.mono(11))
                let shown = row?.stages.isEmpty == false
                    ? row!.stages.map { (String($0.index + 1), $0.date ?? "", Format.clock($0.startAt, locale: model.locale, timeZone: model.zone), Format.duration($0.estimatedDurationMin)) }
                    : stages
                ForEach(Array(shown.enumerated()), id: \.offset) { index, stage in
                    Card {
                        Text(model.t("race.stage", ["n": String(index + 1)])).font(Typeface.body(15, weight: .bold))
                        Text("\(stage.1) \(stage.2) · \(stage.3)").font(Typeface.mono(12))
                    }
                }
                ChoiceRow(selected: false, action: {
                    stages.append((String(stages.count + 1), "", "15:00", "1:00"))
                }) { Text(model.t("race.addStage")) }
                Text(model.t("race.multiNote")).font(Typeface.body(13))
            } else {
                Text(model.t("race.aids")).font(Typeface.mono(11))
                ForEach(Array(aids.enumerated()), id: \.offset) { index, aid in
                    ChoiceRow(selected: editingAid == index, action: { editingAid = index }) {
                        HStack {
                            Text("km \(aid.0)")
                            Spacer()
                            Text([aid.1 ? model.t("gear.water") : nil, aid.2 ? model.t("wk.isotonic") : nil, aid.3 ? model.t("race.gels") : nil].compactMap { $0 }.joined(separator: " · "))
                                .font(Typeface.body(13))
                        }
                    }
                }
                ChoiceRow(selected: false, action: { aids.append(("", true, false, false)) }) { Text(model.t("race.addAid")) }
            }
            if let editingAid, aids.indices.contains(editingAid) {
                Card {
                    Text(model.t("race.addAid")).font(Typeface.mono(11))
                    Field(label: model.t("race.km"), value: Binding(get: { aids[editingAid].0 }, set: { aids[editingAid].0 = $0 }))
                    Text(model.t("race.offers")).font(Typeface.mono(11))
                    Pill(title: model.t("gear.water"), selected: aids[editingAid].1) { aids[editingAid].1.toggle() }
                    Pill(title: model.t("wk.isotonic"), selected: aids[editingAid].2) { aids[editingAid].2.toggle() }
                    Pill(title: model.t("race.gels"), selected: aids[editingAid].3) { aids[editingAid].3.toggle() }
                    PrimaryButton(title: model.t("common.save")) { self.editingAid = nil }
                }
            }
            PrimaryButton(title: model.t("race.save")) {}
        }
    }
}

struct StrategyScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var race: LoadState<RaceResponse> = .loading
    @State private var picked: String?
    @State private var km = ""

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch race {
                case .ready(let body): ready(body.race)
                case .error(let code): Screen { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") {
            guard let token = model.token else { return }
            race = await load { try await ApiClient.send("/races/\(id)", token: token) }
        }
    }

    private func ready(_ row: RaceDTO) -> some View {
        let plans = row.strategies
        let chosen = picked ?? plans.first(where: \.chosen)?.id
        return Screen(title: plans.count > 1 ? model.t("race.pick") : model.t("race.your"), kicker: model.t("race.strategy"), back: true) {
            PreviewNote()
            if plans.isEmpty {
                Text(model.t("race.where")).font(Typeface.display(22))
                Text(model.t("race.whereHelp"))
                ForEach(row.aidStations) { aid in
                    Card {
                        HStack {
                            Text("km \(aid.kmMark)")
                            Spacer()
                            Text(offer(aid)).font(Typeface.body(13))
                        }
                    }
                }
                Field(label: model.t("race.km"), value: $km)
                Text(model.t("race.noPlans")).font(Typeface.body(13))
                PrimaryButton(title: model.t("race.generate")) {}
            } else {
                ForEach(Array(plans.enumerated()), id: \.element.id) { index, plan in
                    let kms = (plan.refillPoints["km"]?.array ?? []).map(\.display).joined(separator: " · ")
                    Card {
                        Text(plan.description.isEmpty ? "\(model.t("race.your")) \(index + 1)" : plan.description).font(Typeface.body(15, weight: .bold))
                        Text(model.t("race.refill")).font(Typeface.mono(11))
                        Text(kms.isEmpty ? "—" : kms).font(Typeface.mono(13))
                        Text(model.t("home.carry")).font(Typeface.mono(11))
                        ForEach(Array((plan.carryList["items"]?.array ?? []).enumerated()), id: \.offset) { _, item in
                            CarryLine(name: item["name"]?.string ?? "—", detail: item["servings"]?.number.map { "\(Int($0)) ×" }, kind: item["name"]?.string ?? "", color: nil)
                        }
                        Button(plan.chosen ? model.t("race.chosen") : model.t("race.use")) { picked = plan.id }
                            .padding(.vertical, 8)
                            .foregroundStyle(chosen == plan.id ? Brand.glucose : Brand.bone)
                    }
                }
            }
        }
    }

    private func offer(_ aid: AidStationDTO) -> String {
        [aid.hasWater ? model.t("gear.water") : nil, aid.hasIsotonic ? model.t("wk.isotonic") : nil, aid.hasGels ? model.t("race.gels") : nil]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

struct LoadingScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    var day: String
    @State private var race: LoadState<RaceResponse> = .loading
    @State private var loading: LoadState<LoadingDayResponse> = .idle
    @State private var dismissed = false

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else if case .error(let code) = race { Screen { ErrorText(code: code) } }
            else if day != "rehearsal", case .error(let code) = loading { Screen { ErrorText(code: code) } }
            else if case .ready(let raceBody) = race, day == "rehearsal" || isReady(loading) {
                content(raceBody.race)
            } else { Screen { LoadingText() } }
        }
        .task(id: "\(model.token ?? "")-\(id)-\(day)") { await reload() }
    }

    private func isReady(_ state: LoadState<LoadingDayResponse>) -> Bool {
        if case .ready = state { return true }
        return false
    }

    private func content(_ race: RaceDTO) -> some View {
        let payload: LoadingDayDTO? = {
            if case .ready(let body) = loading { return body.loadingDay }
            return nil
        }()
        let parsed = JsonParse.mealsOf(payload?.meals)
        return Screen(title: day == "rehearsal" ? model.t("load.rehearsal") : model.t("load.title"), back: true) {
            if day == "rehearsal" {
                Text(model.t("load.copy.rehearsal"))
                if let date = race.rehearsal?.date {
                    Text(Format.day(date, locale: model.locale, timeZone: model.zone)).font(Typeface.mono(14))
                }
                if dismissed { Text(model.t("load.dismissHelp")).font(Typeface.body(13)) }
                else { GhostButton(title: model.t("load.dismiss")) { dismissed = true } }
                PreviewNote()
            } else if let payload {
                Text(model.t("load.dayTarget")).font(Typeface.mono(11))
                HStack(alignment: .firstTextBaseline) {
                    Text(Format.number(payload.targetCarbsG, locale: model.locale)).font(Typeface.display(40))
                    Text(" g")
                }
                Text(model.t("load.perKg", ["g": String(payload.gPerKg)])).font(Typeface.body(13))
                Text(day == "d-2" ? model.t("load.copy.d2") : model.t("load.copy.d1")).font(Typeface.body(13))
                Text(model.t("load.guidance")).font(Typeface.mono(11))
                Text(model.t("load.fiber"))
                if day == "d-1" { Text(model.t("load.dinner")) }
                Text(model.t("load.morning"))
                ForEach(parsed.guidance, id: \.self) { line in Text(line).font(Typeface.body(13)) }
                Text(model.t("load.meals")).font(Typeface.mono(11))
                ForEach(parsed.meals) { meal in
                    Card {
                        HStack {
                            Text(meal.name).font(Typeface.body(15, weight: .bold))
                            Spacer()
                            Text("\(meal.carbsG.map { String(Int($0)) } ?? "—") g").font(Typeface.mono(13))
                        }
                        Text(model.t("load.example")).font(Typeface.body(13))
                        if let example = meal.example {
                            Text("\(example)\(meal.portionG.map { " · \(Int($0)) g" } ?? "")")
                        }
                        if let fodmap = meal.fodmap {
                            Text(fodmap == "LOW" ? model.t("load.low") : model.t("load.high"))
                        }
                    }
                }
                NoteCard { Text(model.t("load.fodmap")) }
                ForEach(Array(parsed.exampleFoods.enumerated()), id: \.offset) { _, food in
                    HStack {
                        Text(food["name"]?.string ?? "")
                        Spacer()
                        Text(food["fodmap"]?.string == "LOW" ? model.t("load.low") : model.t("load.high"))
                    }
                }
            } else {
                Text(model.t("common.empty"))
            }
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        race = await load { try await ApiClient.send("/races/\(id)", token: token) }
        if day != "rehearsal" {
            loading = await load { try await ApiClient.send("/races/\(id)/loading/\(day)", token: token) }
        }
    }
}

struct BreakfastScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var breakfast: LoadState<BreakfastResponse> = .loading
    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("brk.title")) { NeedSignIn() } }
            else {
                switch breakfast {
                case .ready(let row):
                    let note = row.note == Copy.contract.breakfastNote["Early"]
                        ? model.t("brk.early")
                        : row.note == Copy.contract.breakfastNote["MissingStart"]
                        ? model.t("brk.missingStart")
                        : model.t("brk.default")
                    Screen(title: model.t("brk.title"), back: true) {
                        Text(model.t("brk.carbs")).font(Typeface.mono(11))
                        HStack(alignment: .firstTextBaseline) {
                            Text(Format.number(row.carbsG, locale: model.locale)).font(Typeface.display(40))
                            Text(" g")
                        }
                        Text(model.t("load.perKg", ["g": String(row.gPerKg)])).font(Typeface.body(13))
                        Text(note)
                        Text(model.t("brk.alarm"))
                        BigStats(items: [
                            (Format.number(row.fluidMl, locale: model.locale), model.t("brk.fluid")),
                            (Format.number(row.sodiumMg, locale: model.locale), model.t("brk.sodium")),
                        ])
                        Card {
                            HStack { Text(model.t("brk.isotonic")); Spacer(); Text("\(Format.number(row.isotonicMl, locale: model.locale)) ml").font(Typeface.mono(14)) }
                            HStack { Text(model.t("brk.water")); Spacer(); Text("\(Format.number(row.waterMl, locale: model.locale)) ml").font(Typeface.mono(14)) }
                        }
                        Text(model.t("brk.derived")).font(Typeface.body(13))
                    }
                case .error(let code): Screen(title: model.t("brk.title"), back: true) { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") {
            guard let token = model.token else { return }
            breakfast = await load { try await ApiClient.send("/races/\(id)/breakfast", token: token) }
        }
    }
}

struct RecoveryScreen: View {
    @Environment(AppModel.self) private var model
    var raceId: String
    var stageId: String
    @State private var recovery: LoadState<StageRecoveryResponse> = .loading
    @State private var race: RaceDTO?
    @State private var sensitive: Bool?

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch recovery {
                case .ready(let body):
                    if let row = body.recovery { ready(row) }
                    else {
                        Screen(title: model.t("rec.title"), back: true) { Text(model.t("rec.missing")) }
                    }
                case .error(let code): Screen(back: true) { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(stageId)") { await reload() }
    }

    private func ready(_ row: StageRecoveryDTO) -> some View {
        let meals = JsonParse.mealsOf(row.meals)
        let intakes = JsonParse.intakesOf(row.meals)
        let liquids = row.meals["liquidsAndGelsOnly"]?.bool == true
        let on = sensitive ?? row.sensitiveStomach
        let source = race?.stages.first { $0.id == stageId }?.arrivalSource
        return Screen(title: model.t("rec.title"), back: true) {
            Text(model.t("rec.gap")).font(Typeface.mono(11))
            Text("\(model.t("rec.\(row.gapCase)"))\(row.gapMin.map { " · \($0) min" } ?? "")").font(Typeface.mono(14))
            Text(model.t("rec.push"))
            Text(model.t("rec.keep")).font(Typeface.body(13))
            if source == "FALLBACK_TIMER" { Text(model.t("rec.fallback")).font(Typeface.body(13)) }
            if source == "PLATFORM_WEBHOOK" { Text(model.t("rec.webhook")).font(Typeface.body(13)) }
            BigStats(items: [
                (Format.number(row.carbsTargetG, locale: model.locale), model.t("rec.carbs")),
                (row.proteinTargetG.map { Format.number($0, locale: model.locale) } ?? "—", model.t("rec.protein")),
                (row.fluidTargetMl.map { Format.number($0, locale: model.locale) } ?? "—", model.t("rec.fluid")),
            ])
            Text("\(model.t("rec.sodium")) \(row.sodiumTargetMg.map(String.init) ?? "—") mg").font(Typeface.body(13))
            if liquids { SweatChip() }
            ChoiceRow(selected: on, action: { sensitive = !on }) {
                VStack(alignment: .leading) {
                    Text(model.t("rec.sensitive")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("rec.sensitiveHelp")).font(Typeface.body(13))
                }
            }
            PreviewNote()
            if !intakes.isEmpty {
                Text(model.t("rec.intakes")).font(Typeface.mono(11))
                ForEach(Array(intakes.enumerated()), id: \.offset) { _, intake in
                    HStack {
                        Text(model.t("rec.offset", ["min": String(Int(intake.offsetMin))])).font(Typeface.mono(13))
                        Spacer()
                        Text("\(intake.carbsG.map { String(Int($0)) } ?? "—") g · \(intake.proteinG.map { String(Int($0)) } ?? "0") g")
                    }
                }
            }
            Text(model.t("load.meals")).font(Typeface.mono(11))
            ForEach(meals.meals) { meal in
                Card {
                    HStack {
                        Text(meal.name).font(Typeface.body(15, weight: .bold))
                        Spacer()
                        Text("\(meal.carbsG.map { String(Int($0)) } ?? "—") g").font(Typeface.mono(13))
                    }
                    Text(model.t("load.example")).font(Typeface.body(13))
                }
            }
            ForEach(meals.guidance, id: \.self) { line in Text(line).font(Typeface.body(13)) }
            NoteCard { Text(model.t("load.fodmap")) }
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        recovery = await load { try await ApiClient.send("/races/stages/\(stageId)/recovery", token: token) }
        if let body: RaceResponse = try? await ApiClient.send("/races/\(raceId)", token: token) { race = body.race }
    }
}

struct SweatScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var test: LoadState<SweatTestResponse> = .loading
    @State private var phase = "protocol"
    @State private var kg = ""

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch test {
                case .ready(let body): ready(body.sweatTest)
                case .error(let code): Screen { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") {
            guard let token = model.token else { return }
            test = await load { try await ApiClient.send("/sweat-tests/\(id)", token: token) }
        }
    }

    private func ready(_ row: SweatTestDTO) -> some View {
        let done = row.status == "COMPLETED" || phase == "result"
        return Screen(
            title: done ? model.t("sweat.rate") : phase == "weight" ? model.t("sweat.weighFirst") : phase == "pushes" ? model.t("sweat.pushes") : model.t("sweat.how"),
            kicker: model.t("type.sweat"),
            back: true
        ) {
            PreviewNote()
            if let moved = row.movedFrom {
                Text(model.t("sweat.moved", ["date": Format.day(moved, locale: model.locale, timeZone: model.zone)])).font(Typeface.body(13))
            }
            if row.status == "AWAITING_DATA" { Text(model.t("sweat.awaiting")) }
            if !done && phase == "protocol" {
                ForEach(Array(["sweat.s1", "sweat.s2", "sweat.s3", "sweat.s4", "sweat.s5", "sweat.s6"].enumerated()), id: \.offset) { index, key in
                    HStack(alignment: .top) {
                        Text("\(index + 1)").font(Typeface.mono(14))
                        Text(model.t(key))
                    }
                }
                PrimaryButton(title: model.t("common.continue")) { phase = "weight" }
                GhostButton(title: model.t("sweat.pushes")) { phase = "pushes" }
            }
            if !done && phase == "weight" {
                Text(model.t("sweat.weighHelp"))
                Field(label: "kg", value: Binding(get: { kg.isEmpty ? (row.preWeightKg.map { String($0) } ?? "") : kg }, set: { kg = $0 }), keyboard: .decimalPad)
                PrimaryButton(title: model.t("sweat.start")) { phase = row.sweatRateLPerH != nil ? "result" : "protocol" }
            }
            if phase == "pushes" && !done {
                Card {
                    ForEach([
                        ("sweat.push.night", "sweat.copy.night"),
                        ("sweat.push.day", "sweat.copy.day"),
                        ("sweat.push.end", "sweat.copy.end"),
                        ("sweat.push.incomplete", "sweat.copy.incomplete"),
                        ("sweat.push.quarterly", "sweat.copy.quarterly"),
                    ], id: \.0) { item in
                        Text(model.t(item.0)).font(Typeface.mono(11))
                        Text("CarbAdapt \(model.t(item.1))")
                    }
                }
            }
            if done {
                HStack(alignment: .firstTextBaseline) {
                    Text(row.sweatRateLPerH.map { Format.number($0, locale: model.locale, digits: 2) } ?? "—").font(Typeface.display(40))
                    Text(" L/h")
                }
                Text(Copy.contract.sweatRateFormula).font(Typeface.mono(12))
                BigStats(items: [
                    (row.temperatureC.map { String($0) } ?? "—", model.t("sweat.temp")),
                    (row.humidityPct.map(String.init) ?? "—", model.t("sweat.humidity")),
                ])
                Text(model.t("sweat.noCompare"))
                PrimaryButton(title: model.t("common.done")) {
                    model.popToRoot()
                    model.tab = .home
                }
            }
        }
    }
}
