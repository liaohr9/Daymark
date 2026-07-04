import Foundation

struct EventSymbolOption: Identifiable {
    let symbolName: String
    let displayName: String

    var id: String { symbolName }

    static let defaults: [EventSymbolOption] = [
        .init(symbolName: "calendar", displayName: "日历"),
        .init(symbolName: "heart", displayName: "纪念日"),
        .init(symbolName: "star", displayName: "重要"),
        .init(symbolName: "flag", displayName: "目标"),
        .init(symbolName: "gift", displayName: "礼物"),
        .init(symbolName: "airplane", displayName: "旅行"),
        .init(symbolName: "briefcase", displayName: "工作"),
        .init(symbolName: "graduationcap", displayName: "学习"),
        .init(symbolName: "house", displayName: "家庭"),
        .init(symbolName: "book", displayName: "阅读"),
        .init(symbolName: "bell", displayName: "提醒"),
        .init(symbolName: "clock", displayName: "时间")
    ]

    static func options(including currentSymbolName: String) -> [EventSymbolOption] {
        let trimmedSymbolName = currentSymbolName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSymbolName.isEmpty else { return defaults }
        guard !defaults.contains(where: { $0.symbolName == trimmedSymbolName }) else { return defaults }

        return [.init(symbolName: trimmedSymbolName, displayName: "当前图标")] + defaults
    }
}
