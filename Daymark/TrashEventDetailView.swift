import SwiftUI

struct TrashEventDetailView: View {
    let event: CountdownEvent
    let onRestore: () -> Void
    let onPermanentDelete: () -> Void

    private var deletedAt: Date {
        event.deletedAt ?? Date()
    }

    private var daysRemaining: Int {
        CountdownEvent.trashDaysRemaining(deletedAt: deletedAt)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Label("已在回收站", systemImage: "trash")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(event.trimmedTitle)
                        .font(.largeTitle.weight(.semibold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)

                    Text("还可恢复 \(daysRemaining) 天")
                        .font(.title3)
                        .foregroundStyle(.primary)

                    Text("删除于 \(deletedAt, format: Date.FormatStyle(date: .abbreviated, time: .shortened))。超过 \(CountdownEvent.trashRetentionDays) 天后会自动永久删除。")
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))

                HStack {
                    Button(action: onRestore) {
                        Label("恢复", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(.borderedProminent)

                    Button(role: .destructive, action: onPermanentDelete) {
                        Label("永久删除", systemImage: "trash.slash")
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .navigationTitle(event.trimmedTitle)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: onRestore) {
                    Label("恢复", systemImage: "arrow.uturn.backward")
                }

                Button(role: .destructive, action: onPermanentDelete) {
                    Label("永久删除", systemImage: "trash.slash")
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .help("永久删除回收站中的选中事件")
            }
        }
    }
}
