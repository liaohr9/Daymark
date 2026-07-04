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

    @ObservedObject private var navigationRouter: DaymarkNavigationRouter

    @AppStorage(DaymarkSharedConstants.defaultEventIDKey) private var defaultEventIDRawValue = ""
    @AppStorage(DaymarkSharedConstants.dayCountConventionKey) private var defaultConventionRawValue = DayCountConvention.zeroBased.rawValue
    @AppStorage(DaymarkSharedConstants.defaultDisplayStyleKey) private var defaultDisplayStyleRawValue = CountdownDisplayStyle.days.rawValue
    @AppStorage(DaymarkSharedConstants.defaultSymbolNameKey) private var defaultSymbolName = DaymarkEventDefaults.symbolName
    @AppStorage(DaymarkSharedConstants.defaultNotificationEnabledKey) private var defaultNotificationEnabled = false
    @AppStorage(DaymarkSharedConstants.defaultNotificationFrequencyKey) private var defaultNotificationFrequencyRawValue = CountdownNotificationFrequency.daily.rawValue
    @AppStorage(DaymarkSharedConstants.defaultNotificationHourKey) private var defaultNotificationHour = DaymarkEventDefaults.notificationHour
    @AppStorage(DaymarkSharedConstants.defaultNotificationMinuteKey) private var defaultNotificationMinute = DaymarkEventDefaults.notificationMinute
    @AppStorage(DaymarkSharedConstants.defaultNotificationWeekdayKey) private var defaultNotificationWeekdayRawValue = CountdownNotificationWeekday.monday.rawValue
    @AppStorage(DaymarkSharedConstants.defaultNotificationLeadTimeKey) private var defaultNotificationLeadTimeRawValue = CountdownNotificationLeadTime.none.rawValue
    @AppStorage(DaymarkSharedConstants.eventSortOrderKey) private var eventSortOrderRawValue = EventSortOrder.targetDateAscending.rawValue

    @State private var selectedEventID: UUID?
    @State private var widgetSnapshotError: String?
    @State private var pendingDeleteEventIDs: [UUID] = []
    @State private var isShowingDeleteConfirmation = false
    @State private var pendingPermanentDeleteEventIDs: [UUID] = []
    @State private var isShowingPermanentDeleteConfirmation = false
    @SceneStorage("daymark.widgetStatusSectionExpanded") private var isWidgetStatusSectionExpanded = true
    @SceneStorage("daymark.eventsSectionExpanded") private var isEventsSectionExpanded = true
    @SceneStorage("daymark.archivedSectionExpanded") private var isArchivedSectionExpanded = true
    @SceneStorage("daymark.trashSectionExpanded") private var isTrashSectionExpanded = true
    @SceneStorage("daymark.eventSearchText") private var eventSearchText = ""

    init(navigationRouter: DaymarkNavigationRouter) {
        _navigationRouter = ObservedObject(wrappedValue: navigationRouter)
    }

    private var defaultDayCountConvention: DayCountConvention {
        DayCountConvention(rawValue: defaultConventionRawValue) ?? .zeroBased
    }

    private var defaultDisplayStyle: CountdownDisplayStyle {
        CountdownDisplayStyle(rawValue: defaultDisplayStyleRawValue) ?? .days
    }

    private var defaultNotificationFrequency: CountdownNotificationFrequency {
        CountdownNotificationFrequency(rawValue: defaultNotificationFrequencyRawValue) ?? .daily
    }

    private var defaultNotificationWeekday: CountdownNotificationWeekday {
        CountdownNotificationWeekday(rawValue: defaultNotificationWeekdayRawValue) ?? .monday
    }

    private var defaultNotificationLeadTime: CountdownNotificationLeadTime {
        CountdownNotificationLeadTime(rawValue: defaultNotificationLeadTimeRawValue) ?? .none
    }

    private var activeEvents: [CountdownEvent] {
        events.filter { !$0.isInTrash }
    }

    private var visibleEvents: [CountdownEvent] {
        sortEvents(searchFilteredEvents(from: regularEvents))
    }

    private var visibleArchivedEvents: [CountdownEvent] {
        sortEvents(searchFilteredEvents(from: archivedEvents))
    }

    private var visibleSidebarEvents: [CountdownEvent] {
        visibleEvents + visibleArchivedEvents
    }

    private var regularEvents: [CountdownEvent] {
        activeEvents.filter { !$0.isArchived }
    }

    private var archivedEvents: [CountdownEvent] {
        activeEvents.filter(\.isArchived)
    }

    private func searchFilteredEvents(from events: [CountdownEvent]) -> [CountdownEvent] {
        guard hasEventSearch else { return events }

        let query = normalizedSearchText
        return events.filter { event in
            event.trimmedTitle.localizedStandardContains(query)
                || event.symbolName.localizedStandardContains(query)
        }
    }

    private var normalizedSearchText: String {
        eventSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasEventSearch: Bool {
        !normalizedSearchText.isEmpty
    }

    private var eventSortOrder: EventSortOrder {
        EventSortOrder(rawValue: eventSortOrderRawValue) ?? .targetDateAscending
    }

    private var trashEvents: [CountdownEvent] {
        events
            .filter { event in
                guard let deletedAt = event.deletedAt else { return false }
                return !CountdownEvent.isTrashExpired(deletedAt: deletedAt)
            }
            .sorted { lhs, rhs in
                (lhs.deletedAt ?? .distantPast) > (rhs.deletedAt ?? .distantPast)
            }
    }

    private var selectedEvent: CountdownEvent? {
        guard let selectedEventID else { return nil }
        return visibleSidebarEvents.first { $0.id == selectedEventID }
    }

    private var selectedTrashEvent: CountdownEvent? {
        guard let selectedEventID else { return nil }
        return trashEvents.first { $0.id == selectedEventID }
    }

    private var pendingDeleteEvents: [CountdownEvent] {
        pendingDeleteEventIDs.compactMap { id in
            activeEvents.first { $0.id == id }
        }
    }

    private var deleteConfirmationTitle: String {
        if let event = pendingDeleteEvents.first, pendingDeleteEvents.count == 1 {
            return "将“\(event.trimmedTitle)”移到回收站？"
        }
        return "将 \(pendingDeleteEvents.count) 个事件移到回收站？"
    }

    private var deleteConfirmationMessage: String {
        "7 天内可以从回收站恢复。桌面小组件会立即移除此事件。"
    }

    private var pendingPermanentDeleteEvents: [CountdownEvent] {
        pendingPermanentDeleteEventIDs.compactMap { id in
            events.first { $0.id == id }
        }
    }

    private var permanentDeleteConfirmationTitle: String {
        if let event = pendingPermanentDeleteEvents.first, pendingPermanentDeleteEvents.count == 1 {
            return "永久删除“\(event.trimmedTitle)”？"
        }
        return "永久删除 \(pendingPermanentDeleteEvents.count) 个事件？"
    }

    private var permanentDeleteConfirmationMessage: String {
        "永久删除后不能恢复。"
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedEventID) {
                if let widgetSnapshotError {
                    Section(isExpanded: $isWidgetStatusSectionExpanded) {
                        Label(widgetSnapshotError, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                            .font(.caption)
                    } header: {
                        SidebarSectionHeader(
                            title: "Widget 状态",
                            isExpanded: $isWidgetStatusSectionExpanded
                        )
                    }
                }

                Section(isExpanded: $isEventsSectionExpanded) {
                    if visibleEvents.isEmpty {
                        Label(
                            hasEventSearch ? "没有匹配的事件" : "暂无事件",
                            systemImage: hasEventSearch ? "magnifyingglass" : "calendar.badge.plus"
                        )
                        .foregroundStyle(.secondary)
                        .font(.caption)
                    } else {
                        ForEach(visibleEvents) { event in
                            EventRowView(
                                event: event,
                                isDefaultEvent: event.id.uuidString == defaultEventIDRawValue
                            )
                                .tag(event.id)
                                .contextMenu {
                                    Button {
                                        selectedEventID = event.id
                                        toggleDefaultEvent(event)
                                    } label: {
                                        Label(
                                            event.id.uuidString == defaultEventIDRawValue ? "取消默认 Widget 事件" : "设为默认 Widget 事件",
                                            systemImage: event.id.uuidString == defaultEventIDRawValue ? "star.slash" : "star"
                                        )
                                    }

                                    Divider()

                                    Button(role: .destructive) {
                                        requestDelete(event)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                        }
                        .onDelete(perform: deleteEvents)
                    }
                } header: {
                    SidebarSectionHeader(
                        title: "事件",
                        isExpanded: $isEventsSectionExpanded
                    )
                }

                Section(isExpanded: $isArchivedSectionExpanded) {
                    if visibleArchivedEvents.isEmpty {
                        Label(
                            hasEventSearch ? "没有匹配的归档事件" : "暂无归档",
                            systemImage: hasEventSearch ? "magnifyingglass" : "archivebox"
                        )
                        .foregroundStyle(.secondary)
                        .font(.caption)
                    } else {
                        ForEach(visibleArchivedEvents) { event in
                            EventRowView(
                                event: event,
                                isDefaultEvent: event.id.uuidString == defaultEventIDRawValue
                            )
                                .tag(event.id)
                                .contextMenu {
                                    Button {
                                        selectedEventID = event.id
                                        toggleDefaultEvent(event)
                                    } label: {
                                        Label(
                                            event.id.uuidString == defaultEventIDRawValue ? "取消默认 Widget 事件" : "设为默认 Widget 事件",
                                            systemImage: event.id.uuidString == defaultEventIDRawValue ? "star.slash" : "star"
                                        )
                                    }

                                    Divider()

                                    Button(role: .destructive) {
                                        requestDelete(event)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                        }
                        .onDelete(perform: deleteArchivedEvents)
                    }
                } header: {
                    SidebarSectionHeader(
                        title: "归档",
                        isExpanded: $isArchivedSectionExpanded
                    )
                }

                Section(isExpanded: $isTrashSectionExpanded) {
                    if trashEvents.isEmpty {
                        Label("回收站为空", systemImage: "trash")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    } else {
                        ForEach(trashEvents) { event in
                            TrashEventRowView(event: event)
                                .tag(event.id)
                                .contextMenu {
                                    Button {
                                        restoreEvent(event)
                                    } label: {
                                        Label("恢复", systemImage: "arrow.uturn.backward")
                                    }

                                    Divider()

                                    Button(role: .destructive) {
                                        requestPermanentDelete(event)
                                    } label: {
                                        Label("永久删除", systemImage: "trash.slash")
                                    }
                                }
                        }

                        Button(role: .destructive, action: requestEmptyTrash) {
                            Label("清空回收站", systemImage: "trash.slash")
                        }
                        .help("永久删除回收站中的事件")
                    }
                } header: {
                    SidebarSectionHeader(
                        title: "回收站",
                        isExpanded: $isTrashSectionExpanded
                    )
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Daymark")
            .searchable(text: $eventSearchText, placement: .sidebar, prompt: "搜索事件")
        } detail: {
            if let selectedEvent {
                EventDetailView(
                    event: selectedEvent,
                    isDefaultEvent: selectedEvent.id.uuidString == defaultEventIDRawValue,
                    onToggleDefault: {
                        toggleDefaultEvent(selectedEvent)
                    },
                    onChanged: {
                        saveAndReloadWidgets()
                    },
                    onAdd: {
                        addEvent()
                    },
                    onRequestDelete: {
                        requestDeleteSelection()
                    }
                )
            } else if let selectedTrashEvent {
                TrashEventDetailView(
                    event: selectedTrashEvent,
                    onRestore: {
                        restoreSelection()
                    },
                    onPermanentDelete: {
                        requestPermanentDeleteSelection()
                    }
                )
            } else {
                ContentUnavailableView(
                    hasEventSearch ? "没有匹配的事件" : "还没有事件",
                    systemImage: hasEventSearch ? "magnifyingglass" : "calendar.badge.plus",
                    description: Text(hasEventSearch ? "调整搜索关键词，或清空搜索后再试。" : "点击工具栏里的加号创建第一个倒计日。")
                )
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: addEvent) {
                            Label("新增事件", systemImage: "plus")
                        }
                        .keyboardShortcut("n", modifiers: .command)
                    }
                }
            }
        }
        .alert(deleteConfirmationTitle, isPresented: $isShowingDeleteConfirmation) {
            Button("移到回收站", role: .destructive) {
                confirmPendingDelete()
            }
            .keyboardShortcut(.defaultAction)
            Button("取消", role: .cancel) {
                pendingDeleteEventIDs.removeAll()
            }
            .keyboardShortcut(.cancelAction)
        } message: {
            Text(deleteConfirmationMessage)
        }
        .alert(permanentDeleteConfirmationTitle, isPresented: $isShowingPermanentDeleteConfirmation) {
            Button("永久删除", role: .destructive) {
                confirmPendingPermanentDelete()
            }
            .keyboardShortcut(.defaultAction)
            Button("取消", role: .cancel) {
                pendingPermanentDeleteEventIDs.removeAll()
            }
            .keyboardShortcut(.cancelAction)
        } message: {
            Text(permanentDeleteConfirmationMessage)
        }
        .onAppear {
            if selectedEventID == nil {
                selectedEventID = visibleSidebarEvents.first?.id ?? trashEvents.first?.id
            }
            if let route = navigationRouter.route {
                applyNavigationRoute(route)
            }
            let selectedID = selectedEventID?.uuidString ?? "nil"
            contentLogger.info(
                "onAppear events=\(events.count) activeEvents=\(activeEvents.count) visibleEvents=\(visibleEvents.count) visibleArchivedEvents=\(visibleArchivedEvents.count) trashEvents=\(trashEvents.count) selectedEventID=\(selectedID, privacy: .public) defaultEventID=\(defaultEventIDRawValue, privacy: .public)"
            )
            saveAndReloadWidgets()
        }
        .onChange(of: navigationRouter.route) { _, route in
            guard let route else { return }
            applyNavigationRoute(route)
        }
    }

    private func addEvent() {
        let target = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        let event = CountdownEvent(
            title: "新事件",
            targetDate: target,
            dayCountConvention: defaultDayCountConvention,
            displayStyle: defaultDisplayStyle,
            notificationEnabled: defaultNotificationEnabled,
            notificationFrequency: defaultNotificationFrequency,
            notificationHour: DaymarkEventDefaults.normalizedHour(defaultNotificationHour),
            notificationMinute: DaymarkEventDefaults.normalizedMinute(defaultNotificationMinute),
            notificationWeekday: defaultNotificationWeekday,
            notificationLeadTime: defaultNotificationLeadTime,
            symbolName: DaymarkEventDefaults.normalizedSymbolName(defaultSymbolName)
        )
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

    private func applyNavigationRoute(_ route: DaymarkNavigationRoute) {
        switch route {
        case .event(let eventID):
            selectEventFromRoute(eventID)
        case .events:
            if hasEventSearch {
                eventSearchText = ""
            }
            selectedEventID = routedDefaultEventID() ?? visibleSidebarEvents.first?.id ?? trashEvents.first?.id
            contentLogger.info(
                "route events selectedEventID=\(selectedEventID?.uuidString ?? "nil", privacy: .public)"
            )
        }
    }

    private func selectEventFromRoute(_ eventID: UUID) {
        if let event = activeEvents.first(where: { $0.id == eventID }) {
            if hasEventSearch && !matchesSearch(event) {
                eventSearchText = ""
            }
            if event.isArchived {
                isArchivedSectionExpanded = true
            } else {
                isEventsSectionExpanded = true
            }
            selectedEventID = eventID
            contentLogger.info(
                "route event selected eventID=\(eventID.uuidString, privacy: .public) archived=\(event.isArchived)"
            )
            return
        }

        if trashEvents.contains(where: { $0.id == eventID }) {
            if hasEventSearch {
                eventSearchText = ""
            }
            isTrashSectionExpanded = true
            selectedEventID = eventID
            contentLogger.info(
                "route trash event selected eventID=\(eventID.uuidString, privacy: .public)"
            )
            return
        }

        contentLogger.info(
            "route event ignored missing eventID=\(eventID.uuidString, privacy: .public)"
        )
    }

    private func routedDefaultEventID() -> UUID? {
        guard let defaultEventID = UUID(uuidString: defaultEventIDRawValue),
              activeEvents.contains(where: { $0.id == defaultEventID }) else {
            return nil
        }
        return defaultEventID
    }

    private func matchesSearch(_ event: CountdownEvent) -> Bool {
        guard hasEventSearch else { return true }

        let query = normalizedSearchText
        return event.trimmedTitle.localizedStandardContains(query)
            || event.symbolName.localizedStandardContains(query)
    }

    private func toggleDefaultEvent(_ event: CountdownEvent) {
        if defaultEventIDRawValue == event.id.uuidString {
            defaultEventIDRawValue = ""
            contentLogger.info(
                "defaultEvent cleared eventID=\(event.id.uuidString, privacy: .public)"
            )
        } else {
            defaultEventIDRawValue = event.id.uuidString
            contentLogger.info(
                "defaultEvent set eventID=\(event.id.uuidString, privacy: .public)"
            )
        }

        saveAndReloadWidgets()
    }

    private func deleteEvents(offsets: IndexSet) {
        let targets = offsets.map { visibleEvents[$0] }
        requestDelete(targets)
    }

    private func deleteArchivedEvents(offsets: IndexSet) {
        let targets = offsets.map { visibleArchivedEvents[$0] }
        requestDelete(targets)
    }

    private func sortEvents(_ events: [CountdownEvent]) -> [CountdownEvent] {
        events.sorted { lhs, rhs in
            switch eventSortOrder {
            case .targetDateAscending:
                if lhs.targetDate == rhs.targetDate {
                    return lhs.trimmedTitle.localizedStandardCompare(rhs.trimmedTitle) == .orderedAscending
                }
                return lhs.targetDate < rhs.targetDate
            case .titleAscending:
                let titleComparison = lhs.trimmedTitle.localizedStandardCompare(rhs.trimmedTitle)
                if titleComparison == .orderedSame {
                    return lhs.targetDate < rhs.targetDate
                }
                return titleComparison == .orderedAscending
            case .createdAtDescending:
                if lhs.createdAt == rhs.createdAt {
                    return lhs.targetDate < rhs.targetDate
                }
                return lhs.createdAt > rhs.createdAt
            case .updatedAtDescending:
                if lhs.updatedAt == rhs.updatedAt {
                    return lhs.targetDate < rhs.targetDate
                }
                return lhs.updatedAt > rhs.updatedAt
            }
        }
    }

    private func requestDelete(_ event: CountdownEvent) {
        requestDelete([event])
    }

    private func requestDeleteSelection() {
        guard let selectedEventID,
              let event = activeEvents.first(where: { $0.id == selectedEventID }) else {
            let selectedID = selectedEventID?.uuidString ?? "nil"
            contentLogger.info(
                "delete selection ignored selectedEventID=\(selectedID, privacy: .public)"
            )
            return
        }

        requestDelete(event)
    }

    private func requestDelete(_ events: [CountdownEvent]) {
        let ids = events.map(\.id)
        guard !ids.isEmpty else { return }
        pendingDeleteEventIDs = ids
        isShowingDeleteConfirmation = true
        contentLogger.info(
            "delete confirmation requested count=\(ids.count)"
        )
    }

    private func confirmPendingDelete() {
        let targets = pendingDeleteEvents
        pendingDeleteEventIDs.removeAll()
        isShowingDeleteConfirmation = false
        contentLogger.info(
            "move to trash confirmation accepted count=\(targets.count)"
        )
        moveEventsToTrash(targets)
    }

    private func moveEventsToTrash(_ events: [CountdownEvent]) {
        let targetIDs = Set(events.map(\.id))
        let deletedAt = Date()

        if let currentSelectionID = selectedEventID, targetIDs.contains(currentSelectionID) {
            selectedEventID = visibleSidebarEvents.first { !targetIDs.contains($0.id) }?.id
        }

        if let defaultEventID = UUID(uuidString: defaultEventIDRawValue), targetIDs.contains(defaultEventID) {
            defaultEventIDRawValue = ""
        }

        for event in events {
            event.deletedAt = deletedAt
            event.updatedAt = deletedAt
            contentLogger.info(
                "moveEventToTrash eventID=\(event.id.uuidString, privacy: .public) deletedAt=\(deletedAt, privacy: .public)"
            )
        }

        saveAndReloadWidgets()
    }

    private func restoreEvent(_ event: CountdownEvent) {
        event.deletedAt = nil
        event.updatedAt = Date()
        selectedEventID = event.id
        contentLogger.info(
            "restoreEvent eventID=\(event.id.uuidString, privacy: .public)"
        )
        saveAndReloadWidgets()
    }

    private func restoreSelection() {
        guard let selectedEventID,
              let event = trashEvents.first(where: { $0.id == selectedEventID }) else {
            let selectedID = selectedEventID?.uuidString ?? "nil"
            contentLogger.info(
                "restore selection ignored selectedEventID=\(selectedID, privacy: .public)"
            )
            return
        }

        restoreEvent(event)
    }

    private func requestPermanentDelete(_ event: CountdownEvent) {
        requestPermanentDelete([event])
    }

    private func requestPermanentDeleteSelection() {
        guard let selectedEventID,
              let event = trashEvents.first(where: { $0.id == selectedEventID }) else {
            let selectedID = selectedEventID?.uuidString ?? "nil"
            contentLogger.info(
                "permanent delete selection ignored selectedEventID=\(selectedID, privacy: .public)"
            )
            return
        }

        requestPermanentDelete(event)
    }

    private func requestPermanentDelete(_ events: [CountdownEvent]) {
        let ids = events.map(\.id)
        guard !ids.isEmpty else { return }
        pendingPermanentDeleteEventIDs = ids
        isShowingPermanentDeleteConfirmation = true
        contentLogger.info(
            "permanent delete confirmation requested count=\(ids.count)"
        )
    }

    private func requestEmptyTrash() {
        requestPermanentDelete(trashEvents)
    }

    private func confirmPendingPermanentDelete() {
        let targets = pendingPermanentDeleteEvents
        pendingPermanentDeleteEventIDs.removeAll()
        isShowingPermanentDeleteConfirmation = false
        contentLogger.info(
            "permanent delete confirmation accepted count=\(targets.count)"
        )
        permanentlyDelete(targets)
    }

    private func permanentlyDelete(_ events: [CountdownEvent]) {
        let targetIDs = Set(events.map(\.id))
        if let currentSelectionID = selectedEventID, targetIDs.contains(currentSelectionID) {
            selectedEventID = visibleSidebarEvents.first { !targetIDs.contains($0.id) }?.id
                ?? trashEvents.first { !targetIDs.contains($0.id) }?.id
        }

        if let defaultEventID = UUID(uuidString: defaultEventIDRawValue), targetIDs.contains(defaultEventID) {
            defaultEventIDRawValue = ""
        }

        for event in events {
            contentLogger.info(
                "permanentlyDeleteEvent eventID=\(event.id.uuidString, privacy: .public)"
            )
            modelContext.delete(event)
        }

        saveAndReloadWidgets()
    }

    private func saveAndReloadWidgets(including additionalEvents: [CountdownEvent] = []) {
        let purgedCount = purgeExpiredTrash()
        contentLogger.info(
            "saveAndReloadWidgets start queryEvents=\(events.count) activeEvents=\(activeEvents.count) visibleEvents=\(visibleEvents.count) visibleArchivedEvents=\(visibleArchivedEvents.count) trashEvents=\(trashEvents.count) additionalEvents=\(additionalEvents.count) purgedTrashEvents=\(purgedCount)"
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
        DaymarkNotificationScheduler.shared.syncNotifications(
            for: mergedSnapshotEvents(including: additionalEvents)
        )
        contentLogger.info("WidgetCenter reloadAllTimelines requested")
    }

    private func saveWidgetSnapshot(including additionalEvents: [CountdownEvent] = []) {
        let defaultEventID = UUID(uuidString: defaultEventIDRawValue)
        let snapshotEvents = mergedSnapshotEvents(including: additionalEvents)
            .filter { !$0.isInTrash }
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

    @discardableResult
    private func purgeExpiredTrash(now: Date = Date()) -> Int {
        let expiredEvents = events.filter { event in
            guard let deletedAt = event.deletedAt else { return false }
            return CountdownEvent.isTrashExpired(deletedAt: deletedAt, now: now)
        }
        guard !expiredEvents.isEmpty else { return 0 }

        contentLogger.info("purgeExpiredTrash count=\(expiredEvents.count)")
        for event in expiredEvents {
            if selectedEventID == event.id {
                selectedEventID = visibleSidebarEvents.first { $0.id != event.id }?.id
            }
            if defaultEventIDRawValue == event.id.uuidString {
                defaultEventIDRawValue = ""
            }
            modelContext.delete(event)
        }

        return expiredEvents.count
    }
}

#Preview {
    ContentView(navigationRouter: DaymarkNavigationRouter())
        .modelContainer(for: CountdownEvent.self, inMemory: true)
}
