import SwiftUI
import WidgetKit
import PriorCore

@main
struct PriorWidgetBundle: WidgetBundle {
    var body: some Widget {
        PriorBoardWidget()
    }
}

struct BoardEntry: TimelineEntry {
    let date: Date
    let state: BoardState
}

struct BoardProvider: TimelineProvider {
    func placeholder(in context: Context) -> BoardEntry {
        BoardEntry(date: .now, state: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (BoardEntry) -> Void) {
        completion(BoardEntry(date: .now, state: BoardStore.read() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BoardEntry>) -> Void) {
        let now = Date()
        let entry = BoardEntry(date: now, state: BoardStore.read() ?? .placeholder)
        let next = DayClock.nextWindowChange(after: now, calendar: .current)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct PriorBoardWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.keremsekerci.prior.board", provider: BoardProvider()) { entry in
            PriorWidgetView(entry: entry)
        }
        .configurationDisplayName("PRIOR")
        .description("Sabah bahsi, gece raporu ve kasa.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct PriorWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BoardEntry

    private var ink: Color { entry.state.isDaytime ? Color(hex: 0x16130F) : Color(hex: 0xF4EFE6) }
    private var muted: Color { entry.state.isDaytime ? Color(hex: 0x6B6358) : Color(hex: 0xA39A8A) }
    private var ground: Color { entry.state.isDaytime ? Color(hex: 0xF4EFE6) : Color(hex: 0x100E0B) }

    var body: some View {
        content
            .containerBackground(for: .widget) {
                switch family {
                case .accessoryInline, .accessoryCircular, .accessoryRectangular:
                    AccessoryWidgetBackground()
                default:
                    ground
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            Text("PRIOR · \(entry.state.headline) \(entry.state.detail)")
        case .accessoryCircular:
            VStack(spacing: 0) {
                Text(entry.state.headline).font(PriorFont.caption)
                Text(entry.state.detail).font(PriorFont.label)
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.state.headline).font(PriorFont.label)
                Text(entry.state.detail).font(PriorFont.cardTitle)
                Text("Kasa \(Format.grouped(entry.state.kasa)) · seri \(entry.state.streak)")
                    .font(PriorFont.caption)
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text("PRIOR")
                    .font(PriorFont.caption)
                    .foregroundStyle(muted)
                Text(entry.state.headline)
                    .font(PriorFont.cardTitle)
                Text(entry.state.detail)
                    .font(PriorFont.title)
                Spacer(minLength: 0)
                Text("Kasa \(Format.grouped(entry.state.kasa)) · seri \(entry.state.streak)")
                    .font(PriorFont.data)
                    .foregroundStyle(muted)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(ink)
        }
    }
}
