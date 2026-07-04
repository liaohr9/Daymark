import AppIntents
import SwiftUI
import WidgetKit
import OSLog

private let widgetQueryLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "WidgetEventQuery"
)

private let widgetTimelineLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "WidgetTimeline"
)

struct EventSelectionIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "选择事件"
    static let description = IntentDescription("选择这个小组件要显示的 Daymark 事件。")

    @Parameter(title: "事件")
    var event: CountdownEventEntity?
}

struct CountdownEventEntity: AppEntity, Identifiable {
    let id: String
    let title: String

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Daymark 事件")
    static let defaultQuery = CountdownEventQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)")
    }

    var uuid: UUID? {
        UUID(uuidString: id)
    }

    init(snapshot: WidgetEventSnapshot) {
        id = snapshot.id.uuidString
        title = snapshot.title
    }
}

struct CountdownEventQuery: EntityQuery {
    func entities(for identifiers: [CountdownEventEntity.ID]) async throws -> [CountdownEventEntity] {
        let identifierSet = Set(identifiers)
        widgetQueryLogger.info(
            "entities(for:) start requestedIdentifiers=\(identifierSet.count)"
        )
        let snapshot = WidgetSnapshotStore.shared.loadSnapshot()
        let entities = snapshot.activeEvents
            .filter { identifierSet.contains($0.id.uuidString) }
            .map(CountdownEventEntity.init)
        widgetQueryLogger.info(
            "entities(for:) result snapshotEvents=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count) matchedEntities=\(entities.count)"
        )
        return entities
    }

    func suggestedEntities() async throws -> [CountdownEventEntity] {
        widgetQueryLogger.info("suggestedEntities start")
        let snapshot = WidgetSnapshotStore.shared.loadSnapshot()
        let entities = snapshot.activeEvents
            .sorted { $0.targetDate < $1.targetDate }
            .map(CountdownEventEntity.init)
        let defaultEventID = snapshot.defaultEventID?.uuidString ?? "nil"
        widgetQueryLogger.info(
            "suggestedEntities result snapshotEvents=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count) returnedEntities=\(entities.count) defaultEventID=\(defaultEventID, privacy: .public)"
        )
        return entities
    }

    func defaultResult() async -> CountdownEventEntity? {
        widgetQueryLogger.info("defaultResult start")
        let snapshot = WidgetSnapshotStore.shared.loadSnapshot()
        let event = snapshot.event(matching: snapshot.defaultEventID)
        let defaultEventID = snapshot.defaultEventID?.uuidString ?? "nil"
        let selectedEventID = event?.id.uuidString ?? "nil"
        widgetQueryLogger.info(
            "defaultResult result snapshotEvents=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count) defaultEventID=\(defaultEventID, privacy: .public) selectedEventID=\(selectedEventID, privacy: .public)"
        )
        return event.map(CountdownEventEntity.init)
    }
}

struct DaymarkWidgetEntry: TimelineEntry {
    let date: Date
    let event: WidgetEventSnapshot?
    let events: [WidgetEventSnapshot]
}

struct DaymarkWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DaymarkWidgetEntry {
        widgetTimelineLogger.info("placeholder requested")
        let events = placeholderEvents()
        return DaymarkWidgetEntry(
            date: Date(),
            event: events.first,
            events: events
        )
    }

    func snapshot(for configuration: EventSelectionIntent, in context: Context) async -> DaymarkWidgetEntry {
        let selectedEventID = configuration.event?.id ?? "nil"
        let familyDescription = String(describing: context.family)
        widgetTimelineLogger.info(
            "snapshot requested family=\(familyDescription, privacy: .public) selectedEventID=\(selectedEventID, privacy: .public)"
        )
        return entry(for: configuration, family: context.family)
    }

    func timeline(for configuration: EventSelectionIntent, in context: Context) async -> Timeline<DaymarkWidgetEntry> {
        let selectedEventID = configuration.event?.id ?? "nil"
        let familyDescription = String(describing: context.family)
        widgetTimelineLogger.info(
            "timeline requested family=\(familyDescription, privacy: .public) selectedEventID=\(selectedEventID, privacy: .public)"
        )
        let snapshot = WidgetSnapshotStore.shared.loadSnapshot()
        let event = resolvedEvent(for: configuration, in: snapshot)
        let events = resolvedEvents(for: configuration, in: snapshot, family: context.family)
        let entryDates = WidgetTimelineSchedule.dailyEntryDates()
        let entries = entryDates.map { date in
            DaymarkWidgetEntry(date: date, event: event, events: events)
        }
        let firstEntryDate = entries.first?.date.description ?? "nil"
        let lastEntryDate = entries.last?.date.description ?? "nil"
        widgetTimelineLogger.info(
            "timeline built entries=\(entries.count) widgetEvents=\(events.count) firstEntryDate=\(firstEntryDate, privacy: .public) lastEntryDate=\(lastEntryDate, privacy: .public)"
        )

        return Timeline(entries: entries, policy: .atEnd)
    }

    private func entry(for configuration: EventSelectionIntent, family: WidgetFamily) -> DaymarkWidgetEntry {
        let snapshot = WidgetSnapshotStore.shared.loadSnapshot()
        let event = resolvedEvent(for: configuration, in: snapshot)
        let events = resolvedEvents(for: configuration, in: snapshot, family: family)

        return DaymarkWidgetEntry(date: Date(), event: event, events: events)
    }

    private func resolvedEvents(
        for configuration: EventSelectionIntent,
        in snapshot: WidgetSnapshot,
        family: WidgetFamily
    ) -> [WidgetEventSnapshot] {
        let selectedEventID = configuration.event?.uuid
        guard family == .systemLarge else {
            return resolvedEvent(for: configuration, in: snapshot).map { [$0] } ?? []
        }

        let events = snapshot.eventsForLargeWidget(matching: selectedEventID)
        let selectedIDLog = selectedEventID?.uuidString ?? "nil"
        let firstIDLog = events.first?.id.uuidString ?? "nil"
        widgetTimelineLogger.info(
            "large events resolved selectedEventID=\(selectedIDLog, privacy: .public) returnedEvents=\(events.count) firstEventID=\(firstIDLog, privacy: .public)"
        )
        return events
    }

    private func resolvedEvent(
        for configuration: EventSelectionIntent,
        in snapshot: WidgetSnapshot
    ) -> WidgetEventSnapshot? {
        let selectedEventID = configuration.event?.uuid
        let event = snapshot.event(matching: selectedEventID)
        let selectedIDLog = selectedEventID?.uuidString ?? "nil"
        let resolvedIDLog = event?.id.uuidString ?? "nil"
        widgetTimelineLogger.info(
            "entry resolved selectedEventID=\(selectedIDLog, privacy: .public) resolvedEventID=\(resolvedIDLog, privacy: .public) snapshotEvents=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count)"
        )

        return event
    }

    private func placeholderEvents() -> [WidgetEventSnapshot] {
        let now = Date()
        let calendar = Calendar.current
        let titles = ["发布日", "旅行", "纪念日", "账单", "会议"]
        let dayOffsets = [30, 12, -118, 3, 45]

        return zip(titles, dayOffsets).map { title, dayOffset in
            WidgetEventSnapshot(
                id: UUID(),
                title: title,
                targetDate: calendar.date(byAdding: .day, value: dayOffset, to: now) ?? now,
                calendarMode: .startOfDay,
                dayCountConvention: .zeroBased,
                displayStyle: .days,
                accentName: "blue",
                symbolName: "calendar",
                isArchived: false
            )
        }
    }
}

struct DaymarkWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: DaymarkWidgetEntry

    var body: some View {
        if family == .systemLarge {
            largeWidgetView
        } else if let event = entry.event {
            singleEventView(event)
        } else {
            emptyView
        }
    }

    @ViewBuilder
    private var largeWidgetView: some View {
        let events = entry.events.isEmpty ? entry.event.map { [$0] } ?? [] : entry.events
        if events.isEmpty {
            emptyView
        } else {
            multiEventView(events)
        }
    }

    private func singleEventView(_ event: WidgetEventSnapshot) -> some View {
        let presentation = CountdownCalculator.presentation(
            for: event.targetDate,
            now: entry.date,
            mode: event.calendarMode,
            convention: event.dayCountConvention,
            displayStyle: event.displayStyle
        )
        let dateStyle = Date.FormatStyle(
            date: .abbreviated,
            time: event.calendarMode == .exactTime ? .shortened : .omitted
        )

        return ZStack {
            eventHeader(event)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            countdownValue(presentation)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            targetDate(event, dateStyle: dateStyle)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(.background, for: .widget)
        .widgetURL(URL(string: "daymark://event/\(event.id.uuidString)"))
        .accessibilityLabel("\(event.title)，\(presentation.accessibilityText)")
    }

    private func multiEventView(_ events: [WidgetEventSnapshot]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .foregroundStyle(.tint)
                Text("Daymark")
                    .font(.headline)
                Spacer(minLength: 0)
                Text("\(events.count) 个事件")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(events) { event in
                    largeEventRow(event)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(.background, for: .widget)
        .widgetURL(URL(string: "daymark://events"))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(events.map { event in
            let presentation = CountdownCalculator.presentation(
                for: event.targetDate,
                now: entry.date,
                mode: event.calendarMode,
                convention: event.dayCountConvention,
                displayStyle: event.displayStyle
            )
            return "\(event.title)，\(presentation.accessibilityText)"
        }.joined(separator: "；"))
    }

    private func largeEventRow(_ event: WidgetEventSnapshot) -> some View {
        let presentation = CountdownCalculator.presentation(
            for: event.targetDate,
            now: entry.date,
            mode: event.calendarMode,
            convention: event.dayCountConvention,
            displayStyle: event.displayStyle
        )
        let dateStyle = Date.FormatStyle(
            date: .abbreviated,
            time: event.calendarMode == .exactTime ? .shortened : .omitted
        )

        return HStack(alignment: .center, spacing: 10) {
            Image(systemName: event.symbolName)
                .font(.headline)
                .foregroundStyle(.tint)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(event.targetDate, format: dateStyle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            largeCountdownValue(presentation)
                .frame(minWidth: 86, alignment: .trailing)
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func largeCountdownValue(_ presentation: CountdownPresentation) -> some View {
        if presentation.status == .today {
            Text("今天")
                .font(.headline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(widgetStatusLabel(presentation.status))
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Text(presentation.valueText)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.58)
            .allowsTightening(true)
        }
    }

    private func eventHeader(_ event: WidgetEventSnapshot) -> some View {
        HStack {
            Image(systemName: event.symbolName)
                .font(.headline)
                .foregroundStyle(.tint)
            Text(event.title)
                .font(.headline)
                .lineLimit(family == .systemSmall ? 2 : 1)
        }
    }

    @ViewBuilder
    private func countdownValue(_ presentation: CountdownPresentation) -> some View {
        if presentation.status == .today {
            Text("就是今天")
                .font(.system(size: family == .systemSmall ? 28 : 38, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.7)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(widgetStatusLabel(presentation.status))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(presentation.valueText)
                    .font(.system(size: family == .systemSmall ? 42 : 58, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(family == .systemSmall ? 0.34 : 0.5)
            }
            .lineLimit(1)
            .minimumScaleFactor(family == .systemSmall ? 0.34 : 0.5)
            .allowsTightening(true)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func widgetStatusLabel(_ status: CountdownStatus) -> String {
        switch status {
        case .future:
            return "还有"
        case .past:
            return "已"
        case .today:
            return "就是今天"
        }
    }

    private func targetDate(_ event: WidgetEventSnapshot, dateStyle: Date.FormatStyle) -> some View {
        HStack(spacing: 4) {
            Text("目标")
            Text(event.targetDate, format: dateStyle)
        }
        .font(family == .systemSmall ? .caption2 : .caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private var emptyView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "calendar.badge.plus")
                .font(.title2)
            Text("还没有事件")
                .font(.headline)
            Text("打开 Daymark 创建一个倒计日。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.background, for: .widget)
    }
}

struct DaymarkWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: DaymarkSharedConstants.widgetKind,
            intent: EventSelectionIntent.self,
            provider: DaymarkWidgetProvider()
        ) { entry in
            DaymarkWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Daymark")
        .description("在桌面显示一个或多个事件的倒计时和计日状态。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct DaymarkWidgetBundle: WidgetBundle {
    var body: some Widget {
        DaymarkWidget()
    }
}
