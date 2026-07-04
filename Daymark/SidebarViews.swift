import SwiftUI

struct EventRowView: View {
    let event: CountdownEvent
    let isDefaultEvent: Bool

    private var presentation: CountdownPresentation {
        CountdownCalculator.presentation(
            for: event.targetDate,
            mode: event.calendarMode,
            convention: event.dayCountConvention,
            displayStyle: event.displayStyle
        )
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(event.trimmedTitle)
                        .lineLimit(1)

                    if isDefaultEvent {
                        Image(systemName: "star.fill")
                            .imageScale(.small)
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("默认 Widget 事件")
                    }
                }
                Text(presentation.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: event.symbolName)
                .foregroundStyle(.tint)
        }
        .opacity(event.isArchived ? 0.55 : 1)
        .accessibilityLabel("\(event.trimmedTitle)，\(isDefaultEvent ? "默认 Widget 事件，" : "")\(presentation.accessibilityText)")
    }
}

struct SidebarSectionHeader: View {
    let title: String
    @Binding var isExpanded: Bool

    var body: some View {
        HStack {
            Text(title)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.15)) {
                isExpanded.toggle()
            }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isExpanded ? "已展开" : "已收起")
    }
}

struct TrashEventRowView: View {
    let event: CountdownEvent

    private var deletedAt: Date {
        event.deletedAt ?? Date()
    }

    private var daysRemaining: Int {
        CountdownEvent.trashDaysRemaining(deletedAt: deletedAt)
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 3) {
                Text(event.trimmedTitle)
                    .lineLimit(1)
                Text("还可恢复 \(daysRemaining) 天")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "trash")
                .foregroundStyle(.secondary)
        }
        .opacity(0.75)
        .accessibilityLabel("\(event.trimmedTitle)，回收站，还可恢复 \(daysRemaining) 天")
    }
}
