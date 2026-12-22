import Foundation

struct CarryItem: Identifiable {
    var id: String { "\(name)-\(detail)-\(containerId ?? "")-\(productId ?? "")" }
    var name: String
    var detail: String
    var containerId: String?
    var productId: String?
    var kind: String
}

struct ScheduleMark: Identifiable {
    var id: String { "\(kind)-\(offsetMin)" }
    var offsetMin: Double
    var kind: String
    var carbsG: Double?
}

struct BlockRow: Identifiable {
    var id: String { "\(name)-\(durationMin)-\(zone ?? "")" }
    var name: String
    var durationMin: Double
    var zone: String?
}

struct MealRow: Identifiable {
    var id: String { name }
    var name: String
    var carbsG: Double?
    var proteinG: Double?
    var fodmap: String?
    var example: String?
    var portionG: Double?
}

enum JsonParse {
    static func carryItems(_ value: JSONValue?) -> [CarryItem] {
        (value?["items"]?.array ?? []).compactMap { item in
            guard item.object != nil else { return nil }
            let name = item["name"]?.string ?? item["containerName"]?.string ?? "—"
            let servings = item["servings"]?.number
            let carbs = item["carryCarbsG"]?.number ?? item["carbsPerServing"]?.number
            let containerName = item["containerName"]?.string
            let detail: String
            if containerName != nil {
                if let servings {
                    detail = "\(Int(servings)) × · \(carbs.map { String(Int($0)) } ?? "—") g"
                } else {
                    detail = name
                }
            } else if let servings {
                detail = "\(Int(servings)) × · \(carbs.map { String(Int($0)) } ?? "—") g"
            } else if let carbs {
                detail = "\(Int(carbs)) g"
            } else {
                detail = ""
            }
            let kind: String
            if containerName != nil {
                kind = "bottle"
            } else if name.lowercased().contains("gel") {
                kind = "gel"
            } else {
                kind = "solid"
            }
            return CarryItem(
                name: containerName ?? name,
                detail: containerName != nil ? name : detail,
                containerId: item["containerId"]?.string,
                productId: item["productId"]?.string,
                kind: kind
            )
        }
    }

    static func scheduleOf(_ value: JSONValue?) -> [ScheduleMark] {
        let allowed: Set<String> = ["water", "isotonic", "gel", "solid"]
        return (value?.array ?? []).compactMap { item in
            guard let offset = item["offsetMin"]?.number, let kind = item["kind"]?.string, allowed.contains(kind) else {
                return nil
            }
            return ScheduleMark(offsetMin: offset, kind: kind, carbsG: item["carbsG"]?.number)
        }
    }

    static func blocksOf(_ value: JSONValue?) -> [BlockRow] {
        (value?.array ?? []).compactMap { item in
            guard let name = item["name"]?.string, let duration = item["durationMin"]?.number else { return nil }
            return BlockRow(name: name, durationMin: duration, zone: item["zone"]?.string)
        }
    }

    static func mealsOf(_ value: JSONValue?) -> (meals: [MealRow], guidance: [String], exampleFoods: [JSONValue]) {
        let meals = (value?["meals"]?.array ?? []).map { row -> MealRow in
            let example = row["example"]
            return MealRow(
                name: row["name"]?.string ?? "—",
                carbsG: row["carbsG"]?.number,
                proteinG: row["proteinG"]?.number,
                fodmap: example?["fodmap"]?.string,
                example: example?["name"]?.string,
                portionG: example?["portionG"]?.number
            )
        }
        let guidance = (value?["guidance"]?.array ?? []).compactMap(\.string)
        return (meals, guidance, value?["exampleFoodList"]?.array ?? [])
    }

    static func intakesOf(_ value: JSONValue?) -> [(offsetMin: Double, carbsG: Double?, proteinG: Double?, form: String?)] {
        (value?["intakes"]?.array ?? []).compactMap { row in
            guard let offset = row["offsetMin"]?.number else { return nil }
            return (offset, row["carbsG"]?.number, row["proteinG"]?.number, row["form"]?.string)
        }
    }
}

func carryIconName(_ name: String, _ kind: String) -> String {
    let text = "\(name) \(kind)".lowercased()
    if text.contains("flask") || kind == "SOFT_FLASK" { return "flask" }
    if text.contains("bladder") || kind == "BLADDER" { return "bladder" }
    if text.contains("gel") || kind == "GEL" { return "gel" }
    if text.contains("solid") || kind == "SOLID" { return "solid" }
    return "bottle"
}

func paintIcon(_ name: String, _ kind: String, _ hex: String?) -> String {
    if let hex, !nearWhite(hex) { return hex }
    return iconTint(name, kind)
}

func nearWhite(_ hex: String) -> Bool {
    let body = hex.replacingOccurrences(of: "#", with: "")
    guard body.count >= 6,
          let red = Int(body.prefix(2), radix: 16),
          let green = Int(body.dropFirst(2).prefix(2), radix: 16),
          let blue = Int(body.dropFirst(4).prefix(2), radix: 16)
    else { return false }
    return red > 220 && green > 220 && blue > 200
}

func iconTint(_ name: String, _ kind: String) -> String {
    let text = name.lowercased()
    if text.contains("red") { return "#E5484D" }
    if text.contains("black") { return "#1B1F27" }
    if text.contains("clear") || text.contains("white") { return "#8A97AB" }
    if text.contains("orange") { return "#FF8A3D" }
    if text.contains("blue") { return "#4DA3FF" }
    if text.contains("yellow") { return "#FFC845" }
    if text.contains("green") { return "#3DDC97" }
    if text.contains("pink") { return "#FF8FB1" }
    if kind == "gel" { return "#FF6A3D" }
    if kind == "solid" { return "#A8672D" }
    if kind == "flask" || kind == "SOFT_FLASK" { return "#FF8A3D" }
    if kind == "bladder" || kind == "BLADDER" { return "#3C4D6C" }
    return "#E5484D"
}
