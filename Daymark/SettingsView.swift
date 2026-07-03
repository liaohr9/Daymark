import SwiftUI
import UserNotifications

struct SettingsView: View {
    @AppStorage(DaymarkSharedConstants.dayCountConventionKey) private var conventionRawValue = DayCountConvention.zeroBased.rawValue
    @State private var notificationAuthorizationStatus: UNAuthorizationStatus?
    @State private var testNotificationMessage: String?
    @State private var isSchedulingTestNotification = false
    @State private var isDeveloperTestingExpanded = false

    var body: some View {
        Form {
            Section("新事件默认值") {
                Picker("第一天规则", selection: $conventionRawValue) {
                    ForEach(DayCountConvention.allCases) { convention in
                        Text(convention.displayName).tag(convention.rawValue)
                    }
                }

                Text("已有事件的第一天规则、显示形式和通知在事件详情里单独设置。桌面小组件会跟随所选事件的配置。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("通知权限") {
                HStack {
                    Label(notificationStatusText, systemImage: notificationStatusIconName)
                    Spacer()
                    Button("请求权限") {
                        DaymarkNotificationScheduler.shared.requestAuthorization { _ in
                            refreshNotificationAuthorizationStatus()
                        }
                    }
                    .disabled(isNotificationAuthorized)
                }

                Text("启用事件通知后，Daymark 会使用 macOS 本地通知在指定时间提醒。若权限被拒绝，需要在系统设置里重新开启。")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                DisclosureGroup("开发者测试", isExpanded: $isDeveloperTestingExpanded) {
                    Button {
                        scheduleTestNotification()
                    } label: {
                        Label("1 分钟后测试通知", systemImage: "bell.badge")
                    }
                    .disabled(isSchedulingTestNotification)

                    if let testNotificationMessage {
                        Text(testNotificationMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 440)
        .onAppear(perform: refreshNotificationAuthorizationStatus)
    }

    private var isNotificationAuthorized: Bool {
        notificationAuthorizationStatus == .authorized || notificationAuthorizationStatus == .provisional
    }

    private var notificationStatusText: String {
        guard let notificationAuthorizationStatus else {
            return "正在检查"
        }

        switch notificationAuthorizationStatus {
        case .authorized:
            return "已允许"
        case .provisional:
            return "临时允许"
        case .denied:
            return "已拒绝"
        case .notDetermined:
            return "尚未请求"
        @unknown default:
            return "未知状态"
        }
    }

    private var notificationStatusIconName: String {
        guard let notificationAuthorizationStatus else {
            return "bell"
        }

        switch notificationAuthorizationStatus {
        case .authorized, .provisional:
            return "bell.fill"
        case .denied:
            return "bell.slash"
        case .notDetermined:
            return "bell.badge"
        @unknown default:
            return "bell"
        }
    }

    private func refreshNotificationAuthorizationStatus() {
        DaymarkNotificationScheduler.shared.authorizationStatus { status in
            notificationAuthorizationStatus = status
        }
    }

    private func scheduleTestNotification() {
        isSchedulingTestNotification = true
        testNotificationMessage = "正在安排测试通知..."

        DaymarkNotificationScheduler.shared.scheduleOneMinuteTestNotification { _, message in
            isSchedulingTestNotification = false
            testNotificationMessage = message
            refreshNotificationAuthorizationStatus()
        }
    }
}
