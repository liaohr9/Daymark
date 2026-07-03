import SwiftUI

struct SettingsView: View {
    @AppStorage(DaymarkSharedConstants.dayCountConventionKey) private var conventionRawValue = DayCountConvention.zeroBased.rawValue

    var body: some View {
        Form {
            Picker("计日规则", selection: $conventionRawValue) {
                ForEach(DayCountConvention.allCases) { convention in
                    Text(convention.displayName).tag(convention.rawValue)
                }
            }

            Text("桌面小组件会显示当前默认事件，或显示每个小组件实例自己选择的事件。事件更新后，Daymark 会请求系统刷新 WidgetKit 时间线。")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 440)
    }
}
