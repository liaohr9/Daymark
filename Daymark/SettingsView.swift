import SwiftUI

struct SettingsView: View {
    @AppStorage(DaymarkSharedConstants.dayCountConventionKey) private var conventionRawValue = DayCountConvention.zeroBased.rawValue

    var body: some View {
        Form {
            Picker("新事件默认第一天规则", selection: $conventionRawValue) {
                ForEach(DayCountConvention.allCases) { convention in
                    Text(convention.displayName).tag(convention.rawValue)
                }
            }

            Text("已有事件的第一天规则和显示形式在事件详情里单独设置。桌面小组件会跟随所选事件的配置。")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 440)
    }
}
