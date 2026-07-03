import SwiftData
import SwiftUI
import WidgetKit
import OSLog

private let contentLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "ContentView"
)

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CountdownEvent.targetDate) private var events: [CountdownEvent]

    @AppStorage(DaymarkSharedConstants.defaultEventIDKey) private var defaultEventIDRawValue = ""
    @AppStorage(DaymarkSharedConstants.dayCountConventionKey) private var conventionRawValue = DayCountConvention.zeroBased.rawValue

    @State private var selectedEventID: UUID?
    @State private var showArchived = false
    @State private var widgetSnapshotError: String?

    private var dayCountConvention: DayCountConvention {
        DayCountConvention(rawValue: conventionRawValue) ?? .zeroBased
    }

    private var visibleEvents: [CountdownEvent] {
        events.filter { showArchived || !$0.isArchived }
    }

    private var selectedEvent: CountdownEvent? {
        guard let selectedEventID else { return visibleEvents.first }
        return visibleEvents.first { $0.id == selectedEventID } ?? visibleEvents.first
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedEventID) {
                if let widgetSnapshotError {
                    Section("Widget 状态") {
                        Label(widgetSnapshotError, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                            .font(.caption)
                    }
                }

                Section("事件") {
                    ForEach(visibleEvents) { event in
                        EventRowView(event: event, convention: dayCountConvention)
                            .tag(event.id)
                    }
                    .onDelete(perform: deleteEvents)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Daymark")
            .toolbar {
                ToolbarItemGroup {
                    Toggle(isOn: $showArchived) {
                        Label("显示归档", systemImage: "archivebox")
                    }
                    .toggleStyle(.button)

                    Button(action: addEvent) {
                        Label("新增事件", systemImage: "plus")
                    }
                    .keyboardShortcut("n", modifiers: .command)
                }
            }
        } detail: {
            if let selectedEvent {
                EventDetailView(
                    event: selectedEvent,
                    isDefaultEvent: selectedEvent.id.uuidString == defaultEventIDRawValue,
                    convention: dayCountConvention,
                    onSetDefault: {
                        defaultEventIDRawValue = selectedEvent.id.uuidString
                        saveAndReloadWidgets()
                    },
                    onChanged: {
                        saveAndReloadWidgets()
                    },
                    onDelete: {
                        deleteEvent(selectedEvent)
                    }
                )
            } else {
                ContentUnavailableView(
                    "还没有事件",
                    systemImage: "calendar.badge.plus",
                    description: Text("点击工具栏里的加号创建第一个倒计日。")
                )
            }
        }
        .onAppear {
            if selectedEventID == nil {
                selectedEventID = visibleEvents.first?.id
            }
            let selectedID = selectedEventID?.uuidString ?? "nil"
            contentLogger.info(
                "onAppear events=\(events.count) visibleEvents=\(visibleEvents.count) selectedEventID=\(selectedID, privacy: .public) defaultEventID=\(defaultEventIDRawValue, privacy: .public)"
            )
            saveWidgetSnapshot()
        }
    }

    private func addEvent() {
        let target = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        let event = CountdownEvent(title: "新事件", targetDate: target)
        modelContext.insert(event)
        selectedEventID = event.id

        if defaultEventIDRawValue.isEmpty {
            defaultEventIDRawValue = event.id.uuidString
        }

        contentLogger.info(
            "addEvent inserted eventID=\(event.id.uuidString, privacy: .public) queryEventsBeforeRefresh=\(events.count) defaultEventID=\(defaultEventIDRawValue, privacy: .public)"
        )
        saveAndReloadWidgets(including: [event])
    }

    private func deleteEvents(offsets: IndexSet) {
        let targets = offsets.map { visibleEvents[$0] }
        targets.forEach(deleteEvent)
    }

    private func deleteEvent(_ event: CountdownEvent) {
        if selectedEventID == event.id {
            selectedEventID = visibleEvents.first { $0.id != event.id }?.id
        }

        if defaultEventIDRawValue == event.id.uuidString {
            defaultEventIDRawValue = ""
        }

        contentLogger.info(
            "deleteEvent eventID=\(event.id.uuidString, privacy: .public) remainingQueryEventsBeforeSave=\(events.count) defaultEventID=\(defaultEventIDRawValue, privacy: .public)"
        )
        modelContext.delete(event)
        saveAndReloadWidgets()
    }

    private func saveAndReloadWidgets(including additionalEvents: [CountdownEvent] = []) {
        contentLogger.info(
            "saveAndReloadWidgets start queryEvents=\(events.count) visibleEvents=\(visibleEvents.count) additionalEvents=\(additionalEvents.count)"
        )
        do {
            try modelContext.save()
            contentLogger.info("modelContext save success")
        } catch {
            contentLogger.error(
                "modelContext save failed error=\(String(describing: error), privacy: .public)"
            )
            assertionFailure("Failed to save Daymark data: \(error)")
        }

        saveWidgetSnapshot(including: additionalEvents)
        WidgetCenter.shared.reloadAllTimelines()
        contentLogger.info("WidgetCenter reloadAllTimelines requested")
    }

    private func saveWidgetSnapshot(including additionalEvents: [CountdownEvent] = []) {
        let defaultEventID = UUID(uuidString: defaultEventIDRawValue)
        let snapshotEvents = mergedSnapshotEvents(including: additionalEvents)
        let defaultIDLog = defaultEventID?.uuidString ?? "nil"
        contentLogger.info(
            "saveWidgetSnapshot preparing queryEvents=\(events.count) additionalEvents=\(additionalEvents.count) snapshotEvents=\(snapshotEvents.count) defaultEventID=\(defaultIDLog, privacy: .public)"
        )
        let snapshot = WidgetSnapshot(
            generatedAt: Date(),
            defaultEventID: defaultEventID,
            events: snapshotEvents.map { $0.snapshot() }
        )
        do {
            try WidgetSnapshotStore.shared.saveSnapshot(snapshot)
            widgetSnapshotError = nil
            contentLogger.info(
                "saveWidgetSnapshot success snapshotEvents=\(snapshotEvents.count)"
            )
        } catch {
            contentLogger.error(
                "saveWidgetSnapshot failed snapshotEvents=\(snapshotEvents.count) error=\(String(describing: error), privacy: .public)"
            )
            widgetSnapshotError = "Widget 数据写入失败：\(error.localizedDescription)"
        }
    }

    private func mergedSnapshotEvents(including additionalEvents: [CountdownEvent]) -> [CountdownEvent] {
        var merged = events
        for event in additionalEvents where !merged.contains(where: { $0.id == event.id }) {
            merged.append(event)
        }
        return merged
    }
}

private struct EventRowView: View {
    let event: CountdownEvent
    let convention: DayCountConvention

    private var status: CountdownStatus {
        CountdownCalculator.status(
            for: event.targetDate,
            mode: event.calendarMode,
            convention: convention
        )
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 3) {
                Text(event.trimmedTitle)
                    .lineLimit(1)
                Text(CountdownCalculator.statusText(for: status))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: event.symbolName)
                .foregroundStyle(.tint)
        }
        .opacity(event.isArchived ? 0.55 : 1)
        .accessibilityLabel("\(event.trimmedTitle)，\(status.accessibilityText)")
    }
}

private struct EventDetailView: View {
    let event: CountdownEvent
    let isDefaultEvent: Bool
    let convention: DayCountConvention
    let onSetDefault: () -> Void
    let onChanged: () -> Void
    let onDelete: () -> Void

    private var status: CountdownStatus {
        CountdownCalculator.status(
            for: event.targetDate,
            mode: event.calendarMode,
            convention: convention
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                preview
                form
            }
            .padding(28)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .navigationTitle(event.trimmedTitle)
        .toolbar {
            ToolbarItemGroup {
                Button(action: onSetDefault) {
                    Label(isDefaultEvent ? "默认 Widget 事件" : "设为默认", systemImage: isDefaultEvent ? "star.fill" : "star")
                }
                .disabled(isDefaultEvent)

                Button(role: .destructive, action: onDelete) {
                    Label("删除", systemImage: "trash")
                }
            }
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(status.label)
                    .font(.title3)
                    .foregroundStyle(.secondary)

                if status != .today {
                    Text("\(status.dayCount)")
                        .font(.system(size: 72, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text("天")
                        .font(.title)
                        .foregroundStyle(.secondary)
                }
            }

            Text(event.trimmedTitle)
                .font(.title2.weight(.medium))

            Text(event.targetDate, format: Date.FormatStyle(date: .abbreviated, time: event.calendarMode == .exactTime ? .shortened : .omitted))
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var form: some View {
        Form {
            TextField("事件名称", text: binding(\.title))

            DatePicker(
                "目标日期",
                selection: binding(\.targetDate),
                displayedComponents: event.calendarMode == .exactTime ? [.date, .hourAndMinute] : [.date]
            )

            Picker("计日模式", selection: Binding(
                get: { event.calendarMode },
                set: {
                    event.calendarMode = $0
                    onChanged()
                }
            )) {
                ForEach(CountdownCalendarMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }

            TextField("SF Symbol", text: binding(\.symbolName))

            Toggle("归档此事件", isOn: binding(\.isArchived))
        }
        .formStyle(.grouped)
    }

    private func binding<Value>(_ keyPath: ReferenceWritableKeyPath<CountdownEvent, Value>) -> Binding<Value> {
        Binding(
            get: { event[keyPath: keyPath] },
            set: { newValue in
                event[keyPath: keyPath] = newValue
                event.updatedAt = Date()
                onChanged()
            }
        )
    }
}

#Preview {
    ContentView()
        .modelContainer(for: CountdownEvent.self, inMemory: true)
}
