import SwiftUI

struct CalendarRow: Identifiable {
    var id: String
    var date: String
    var route: Route
    var title: String
    var meta: String
    var chip: String?
}

struct CalendarScreen: View {
    @Environment(AppModel.self) private var model
    @State private var workouts: LoadState<WorkoutList> = .loading
    @State private var races: [RaceDTO] = []
    @State private var sweat: [SweatTestDTO] = []

    var body: some View {
        Group {
            if model.token == nil {
                Screen(title: model.t("common.calendar")) { NeedSignIn() }
            } else {
                switch workouts {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready: ready
                }
            }
        }
        .task(id: model.token) { await reload() }
    }

    private var ready: some View {
        let today = Format.todayKey(model.zone)
        let rows = buildRows()
        let groups = Dictionary(grouping: rows, by: \.date)
        return Screen(
            title: model.t("common.calendar"),
            action: AnyView(Button("+") { model.go(.calendarNew) })
        ) {
            if rows.isEmpty { Text(model.t("cal.empty")).font(Typeface.body(13)) }
            ForEach(groups.keys.sorted(), id: \.self) { date in
                Text(date < today
                     ? model.t("cal.past", ["day": Format.day(date, locale: model.locale, timeZone: model.zone)])
                     : date == today
                     ? model.t("cal.today", ["day": Format.day(date, locale: model.locale, timeZone: model.zone)])
                     : model.t("cal.upcoming", ["day": Format.day(date, locale: model.locale, timeZone: model.zone)]))
                .font(Typeface.mono(11))
                ForEach(groups[date] ?? []) { item in
                    TodoLink(title: item.title, detail: item.meta) { model.go(item.route) }
                }
            }
        }
    }

    private func buildRows() -> [CalendarRow] {
        guard case .ready(let list) = workouts else { return [] }
        var rows: [CalendarRow] = []
        let workoutsList = list.workouts
        for workout in workoutsList {
            guard let date = workout.plannedDate else { continue }
            rows.append(CalendarRow(
                id: workout.id,
                date: date,
                route: .workout(workout.id),
                title: workout.name,
                meta: meta(workout),
                chip: workout.kind == "SWEAT_TEST" ? "SWEAT" : workout.workoutType
            ))
        }
        for race in races {
            if let date = race.date {
                rows.append(CalendarRow(id: "race-\(race.id)", date: date, route: .breakfast(race.id), title: race.name, meta: model.t("cal.race"), chip: nil))
            }
            for day in race.loadingDays {
                guard let date = day.date else { continue }
                rows.append(CalendarRow(
                    id: day.id,
                    date: date,
                    route: .loading(race.id, day.day == "D_MINUS_2" ? "d-2" : "d-1"),
                    title: race.name,
                    meta: model.t("cal.loading"),
                    chip: nil
                ))
            }
            if race.rehearsal?.status == "SUGGESTED", let date = race.rehearsal?.date, let rehearsal = race.rehearsal {
                rows.append(CalendarRow(id: rehearsal.id, date: date, route: .loading(race.id, "rehearsal"), title: race.name, meta: model.t("cal.rehearsal"), chip: nil))
            }
            for stage in race.stages {
                guard let date = stage.date else { continue }
                rows.append(CalendarRow(
                    id: stage.id,
                    date: date,
                    route: stage.recovery != nil ? .recovery(race.id, stage.id) : .raceEdit(race.id),
                    title: "\(race.name) · \(model.t("race.stage", ["n": String(stage.index + 1)]))",
                    meta: model.t("cal.stage"),
                    chip: nil
                ))
            }
        }
        let listedWorkoutIds = Set(workoutsList.map(\.id))
        for test in sweat where test.scheduledFor != nil {
            let orphan = test.workoutId == nil
            let completedOffCalendar = test.status == "COMPLETED" && (test.workoutId.map { !listedWorkoutIds.contains($0) } ?? true)
            guard orphan || completedOffCalendar else { continue }
            rows.append(CalendarRow(
                id: test.id,
                date: test.scheduledFor ?? "",
                route: .sweat(test.id),
                title: model.t("type.sweat"),
                meta: test.status == "COMPLETED"
                    ? model.t("sweat.rate")
                    : test.movedFrom.map { model.t("sweat.moved", ["date": Format.day($0, locale: model.locale, timeZone: model.zone)]) } ?? model.t("common.mustComplete"),
                chip: "SWEAT"
            ))
        }
        return rows.sorted { $0.date == $1.date ? $0.title < $1.title : $0.date < $1.date }
    }

    private func meta(_ workout: WorkoutDTO) -> String {
        let duration = Format.duration(workout.durationMin)
        if workout.needsIntake { return "\(duration) · \(model.t("cal.addIntake"))" }
        if let gh = workout.fuelingPlan?.targetGPerH, workout.status == "PLANNED" {
            return "\(duration) · \(model.t("cal.ghTarget", ["gh": String(gh)]))"
        }
        if let plan = workout.fuelingPlan {
            return "\(duration) · \(Format.number(plan.totalCarbsG, locale: model.locale)) g · \(Format.number(plan.totalFluidMl, locale: model.locale)) ml"
        }
        return duration
    }

    private func reload() async {
        guard let token = model.token else { return }
        workouts = .loading
        let today = Format.todayKey(model.zone)
        workouts = await load { try await ApiClient.send("/workouts?from=\(Format.addDays(today, -21))&to=\(Format.addDays(today, 60))", token: token) }
        if let body: RaceList = try? await ApiClient.send("/races", token: token) { races = body.races }
        if let body: SweatTestList = try? await ApiClient.send("/sweat-tests", token: token) { sweat = body.sweatTests }
    }
}

struct ManualWorkoutScreen: View {
    @Environment(AppModel.self) private var model
    @State private var date = ""
    @State private var hours = "2"
    @State private var minutes = "00"
    @State private var type = "BASE"
    @State private var saved = false
    private let types = ["BASE", "THRESHOLD", "VO2MAX", "ANAEROBIC", "RECOVERY"]

    var body: some View {
        if saved {
            Screen(title: model.t("man.ready"), kicker: model.t("man.added"), back: true) {
                PreviewNote()
                Card {
                    HStack {
                        Text(model.t("type.\(type)")).font(Typeface.body(16, weight: .bold))
                        Spacer()
                        TypeChip(type: type)
                    }
                    Text("\(date.isEmpty ? "—" : date) · \(hours):\(minutes.count == 1 ? "0\(minutes)" : minutes)")
                        .font(Typeface.mono(13))
                }
                Text(model.t("man.carry")).font(Typeface.mono(11))
                Text(model.t("man.noPlan")).font(Typeface.body(13))
                NoteCard {
                    Text(model.t("dev.get")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("man.device"))
                }
                PrimaryButton(title: model.t("common.done")) { model.pop() }
            }
        } else {
            Screen(title: model.t("man.title"), kicker: model.t("common.calendar"), back: true) {
                PreviewNote()
                Field(label: model.t("man.date"), value: $date)
                Field(label: model.t("wk.duration"), value: $hours, keyboard: .numberPad)
                Field(label: model.t("wk.duration"), value: $minutes, keyboard: .numberPad)
                Text(model.t("wk.type")).font(Typeface.mono(11))
                FlowPills(items: types.map { ($0, model.t("type.\($0)")) }, selected: type) { type = $0 }
                PrimaryButton(title: model.t("common.save")) { saved = true }
            }
        }
    }
}

struct FlowPills: View {
    var items: [(String, String)]
    var selected: String
    var pick: (String) -> Void
    var body: some View {
        FlexibleWrap(items: items) { item in
            Pill(title: item.1, selected: selected == item.0) { pick(item.0) }
        }
    }
}

struct FlexibleWrap<Item, Content: View>: View {
    var items: [Item]
    @ViewBuilder var content: (Item) -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                content(item)
            }
        }
    }
}
