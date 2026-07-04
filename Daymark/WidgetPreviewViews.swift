import SwiftUI

struct EventWidgetPreviewGallery: View {
    let event: CountdownEvent

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 16) {
                EventWidgetPreviewCard(event: event, family: .small)
                EventWidgetPreviewCard(event: event, family: .medium)
            }

            VStack(alignment: .leading, spacing: 16) {
                EventWidgetPreviewCard(event: event, family: .small)
                EventWidgetPreviewCard(event: event, family: .medium)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private enum EventWidgetPreviewFamily {
    case small
    case medium

    var width: CGFloat {
        switch self {
        case .small:
            180
        case .medium:
            360
        }
    }

    var height: CGFloat {
        180
    }

    var cornerRadius: CGFloat {
        switch self {
        case .small:
            28
        case .medium:
            26
        }
    }

    var contentPadding: EdgeInsets {
        switch self {
        case .small:
            EdgeInsets(top: 18, leading: 18, bottom: 16, trailing: 18)
        case .medium:
            EdgeInsets(top: 20, leading: 22, bottom: 18, trailing: 22)
        }
    }

    var titleLineLimit: Int {
        switch self {
        case .small:
            2
        case .medium:
            1
        }
    }

    var valueFontSize: CGFloat {
        switch self {
        case .small:
            42
        case .medium:
            58
        }
    }

    var todayFontSize: CGFloat {
        switch self {
        case .small:
            28
        case .medium:
            38
        }
    }

    var minimumScaleFactor: CGFloat {
        switch self {
        case .small:
            0.34
        case .medium:
            0.5
        }
    }

    var targetDateFont: Font {
        switch self {
        case .small:
            .caption2
        case .medium:
            .caption
        }
    }
}

private struct EventWidgetPreviewCard: View {
    let event: CountdownEvent
    let family: EventWidgetPreviewFamily

    private var presentation: CountdownPresentation {
        CountdownCalculator.presentation(
            for: event.targetDate,
            mode: event.calendarMode,
            convention: event.dayCountConvention,
            displayStyle: event.displayStyle
        )
    }

    private var dateStyle: Date.FormatStyle {
        Date.FormatStyle(
            date: .abbreviated,
            time: event.calendarMode == .exactTime ? .shortened : .omitted
        )
    }

    var body: some View {
        ZStack {
            eventHeader
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            countdownValue
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            targetDate
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .padding(family.contentPadding)
        .frame(width: family.width, height: family.height)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: family.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: family.cornerRadius, style: .continuous)
                .strokeBorder(.primary.opacity(0.08))
        }
        .shadow(color: .black.opacity(0.16), radius: 14, x: 0, y: 8)
        .accessibilityLabel("\(event.trimmedTitle)，\(presentation.accessibilityText)")
    }

    private var eventHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: event.symbolName)
                .font(.headline)
                .foregroundStyle(.tint)

            Text(event.trimmedTitle)
                .font(.headline)
                .lineLimit(family.titleLineLimit)
                .minimumScaleFactor(0.75)
        }
    }

    @ViewBuilder
    private var countdownValue: some View {
        if presentation.status == .today {
            Text("就是今天")
                .font(.system(size: family.todayFontSize, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(widgetStatusLabel(presentation.status))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(presentation.valueText)
                    .font(.system(size: family.valueFontSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            .lineLimit(1)
            .minimumScaleFactor(family.minimumScaleFactor)
            .allowsTightening(true)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var targetDate: some View {
        HStack(spacing: 4) {
            Text("目标")
            Text(event.targetDate, format: dateStyle)
        }
        .font(family.targetDateFont)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private func widgetStatusLabel(_ status: CountdownStatus) -> String {
        switch status {
        case .future:
            "还有"
        case .past:
            "已"
        case .today:
            "就是今天"
        }
    }
}
