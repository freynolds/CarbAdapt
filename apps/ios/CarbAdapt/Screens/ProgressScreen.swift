import SwiftUI

struct ProgressScreen: View {
    @Environment(AppModel.self) private var model
    @State private var progress: LoadState<ProgressResponse> = .loading
    @State private var workouts: [WorkoutDTO] = []

    var body: some View {
        Group {
            if model.token == nil {
                Screen(title: model.t("prog.title")) { NeedSignIn() }
            } else {
                switch progress {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready(let data): ready(data)
                }
            }
        }
        .task(id: model.token) { await reload() }
    }

    private func ready(_ data: ProgressResponse) -> some View {
        let duration = Dictionary(uniqueKeysWithValues: workouts.compactMap { workout -> (String, Int)? in
            guard let minutes = workout.durationMin else { return nil }
            return (workout.id, minutes)
        })
        let points = data.sessions.compactMap { session -> (ProgressSessionDTO, Int, String)? in
            guard let minutes = duration[session.workoutId], let intake = session.intakeCarbsG else { return nil }
            let gh = Int((Double(intake) / (Double(minutes) / 60)).rounded())
            return (session, gh, worst([session.symptomUpper, session.symptomLower, session.symptomSystemic]) ?? "NONE")
        }.suffix(12)
        let maxGh = max(40, points.map(\.1).max() ?? 0)
        return Screen(title: model.t("prog.title")) {
            Text(model.t("prog.now")).font(Typeface.mono(11))
            HStack(alignment: .firstTextBaseline) {
                Text(data.toleratedGh.map(String.init) ?? "—").font(Typeface.display(40))
                Text(" g/h").font(Typeface.body(18))
            }
            Card {
                Text(model.t("prog.streak")).font(Typeface.mono(11))
                Text(model.t("prog.streakHelp")).font(Typeface.body(13))
                Text("\(data.streak)").font(Typeface.mono(28))
            }
            Text(model.t("prog.chart")).font(Typeface.mono(11))
            if points.isEmpty {
                Text(model.t("prog.empty")).font(Typeface.body(13))
            } else {
                ChartView(points: Array(points), maxGh: maxGh) { workoutId in
                    model.go(.workout(workoutId))
                }
            }
            HStack {
                ForEach(["NONE", "MILD", "MODERATE", "SEVERE"], id: \.self) { symptom in
                    HStack(spacing: 4) {
                        Circle().fill(symptomColor(symptom)).frame(width: 8, height: 8)
                        Text(model.t("symptom.\(symptom)")).font(Typeface.body(11))
                    }
                }
            }
        }
    }

    private func worst(_ values: [String?]) -> String? {
        let order = ["NONE", "MILD", "MODERATE", "SEVERE"]
        var best = -1
        var found: String?
        for value in values {
            guard let value, let rank = order.firstIndex(of: value) else { continue }
            if rank > best {
                best = rank
                found = value
            }
        }
        return found
    }

    private func reload() async {
        guard let token = model.token else { return }
        progress = .loading
        let today = Format.todayKey(model.zone)
        progress = await load { try await ApiClient.send("/achievements/progress", token: token) }
        if let body: WorkoutList = try? await ApiClient.send("/workouts?from=\(Format.addDays(today, -180))&to=\(today)", token: token) {
            workouts = body.workouts
        }
    }
}

struct ChartView: View {
    var points: [(ProgressSessionDTO, Int, String)]
    var maxGh: Int
    var open: (String) -> Void
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .topLeading) {
                ForEach([0.0, 0.5, 1.0], id: \.self) { fraction in
                    let y = 160 - fraction * 140
                    Path { path in
                        path.move(to: CGPoint(x: 28, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                    .stroke(Brand.lineDark, lineWidth: 1)
                    Text("\(Int((Double(maxGh) * fraction).rounded()))")
                        .font(Typeface.body(10))
                        .position(x: 12, y: y - 4)
                }
                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    let x = 36 + CGFloat(index) * (270 / CGFloat(max(points.count - 1, 1)))
                    let y = 160 - (CGFloat(point.1) / CGFloat(maxGh)) * 140
                    Button { open(point.0.workoutId) } label: {
                        Circle()
                            .fill(symptomColor(point.2))
                            .frame(width: 14, height: 14)
                    }
                    .position(x: x, y: y)
                }
            }
        }
        .frame(height: 180)
    }
}
