import Foundation

enum EventSortOrder: String, CaseIterable, Identifiable {
    case targetDateAscending
    case titleAscending
    case createdAtDescending
    case updatedAtDescending

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .targetDateAscending:
            "目标日期"
        case .titleAscending:
            "名称"
        case .createdAtDescending:
            "最近创建"
        case .updatedAtDescending:
            "最近修改"
        }
    }

    var systemImageName: String {
        switch self {
        case .targetDateAscending:
            "calendar"
        case .titleAscending:
            "textformat"
        case .createdAtDescending:
            "plus.circle"
        case .updatedAtDescending:
            "clock.arrow.circlepath"
        }
    }
}
