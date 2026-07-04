import SwiftUI

struct EventDetailView: View {
    let event: CountdownEvent
    let isDefaultEvent: Bool
    let onToggleDefault: () -> Void
    let onChanged: () -> Void
    let onAdd: () -> Void
    let onRequestDelete: () -> Void

    private var symbolOptions: [EventSymbolOption] {
        EventSymbolOption.options(including: event.symbolName)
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
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: onAdd) {
                    Label("新增事件", systemImage: "plus")
                }
                .keyboardShortcut("n", modifiers: .command)

                Button(action: onToggleDefault) {
                    Label {
                        Text(isDefaultEvent ? "取消默认" : "设为默认")
                    } icon: {
                        Image(systemName: isDefaultEvent ? "star.fill" : "star")
                            .foregroundStyle(isDefaultEvent ? .yellow : .primary)
                    }
                }
                .help(isDefaultEvent ? "取消默认 Widget 事件" : "设为默认 Widget 事件")

                Button(role: .destructive, action: onRequestDelete) {
                    Label("删除", systemImage: "trash")
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .help("删除选中事件")
            }
        }
    }

    private var preview: some View {
        EventWidgetPreviewGallery(event: event)
    }

    private var form: some View {
        Form {
            Section("事件详情") {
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

                Picker("第一天", selection: binding(\.dayCountConvention)) {
                    ForEach(DayCountConvention.allCases) { convention in
                        Text(convention.displayName).tag(convention)
                    }
                }
                .pickerStyle(.segmented)

                Picker("显示形式", selection: binding(\.displayStyle)) {
                    ForEach(CountdownDisplayStyle.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }

                Picker("图标", selection: binding(\.symbolName)) {
                    ForEach(symbolOptions) { option in
                        Label(option.displayName, systemImage: option.symbolName)
                            .tag(option.symbolName)
                    }
                }
                .pickerStyle(.menu)
            }

            Section("通知") {
                Toggle("启用通知", isOn: binding(\.notificationEnabled))

                if event.notificationEnabled {
                    Picker("重复", selection: binding(\.notificationFrequency)) {
                        ForEach(CountdownNotificationFrequency.allCases) { frequency in
                            Text(frequency.displayName).tag(frequency)
                        }
                    }

                    if event.notificationFrequency == .weekly {
                        Picker("星期", selection: binding(\.notificationWeekday)) {
                            ForEach(CountdownNotificationWeekday.allCases) { weekday in
                                Text(weekday.displayName).tag(weekday)
                            }
                        }
                    }

                    DatePicker(
                        "时间",
                        selection: notificationTimeBinding,
                        displayedComponents: [.hourAndMinute]
                    )

                    Picker("目标提醒", selection: binding(\.notificationLeadTime)) {
                        ForEach(CountdownNotificationLeadTime.allCases) { leadTime in
                            Text(leadTime.displayName).tag(leadTime)
                        }
                    }

                    Text(notificationSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Toggle("归档此事件", isOn: binding(\.isArchived))
            }
        }
        .formStyle(.grouped)
    }

    private var notificationTimeBinding: Binding<Date> {
        Binding(
            get: {
                var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                components.hour = DaymarkNotificationSchedule.normalizedHour(event.notificationHour)
                components.minute = DaymarkNotificationSchedule.normalizedMinute(event.notificationMinute)
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { newValue in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                event.notificationHour = DaymarkNotificationSchedule.normalizedHour(components.hour ?? 9)
                event.notificationMinute = DaymarkNotificationSchedule.normalizedMinute(components.minute ?? 0)
                event.updatedAt = Date()
                onChanged()
            }
        )
    }

    private var notificationSummary: String {
        let timeText = String(
            format: "%02d:%02d",
            DaymarkNotificationSchedule.normalizedHour(event.notificationHour),
            DaymarkNotificationSchedule.normalizedMinute(event.notificationMinute)
        )

        switch event.notificationFrequency {
        case .daily:
            return "每天 \(timeText) 通知。\(targetReminderSummary)"
        case .weekly:
            return "每周\(event.notificationWeekday.displayName) \(timeText) 通知。\(targetReminderSummary)"
        case .yearly:
            let components = Calendar.current.dateComponents([.month, .day], from: event.targetDate)
            let month = components.month ?? 1
            let day = components.day ?? 1
            return "每年 \(month) 月 \(day) 日 \(timeText) 通知。\(targetReminderSummary)"
        }
    }

    private var targetReminderSummary: String {
        guard event.notificationLeadTime != .none else { return "" }
        return " 目标日前提醒：\(event.notificationLeadTime.displayName)。"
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
