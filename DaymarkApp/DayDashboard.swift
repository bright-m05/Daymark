import SwiftUI
import DaymarkCore

/// One filter model controls both the visible list and its focus card.
enum DayListFilter: String, CaseIterable {
    case all, countdown, record
    var title: String {
        switch self { case .all: l("全部", "All"); case .countdown: l("倒数日", "Until"); case .record: l("记录日", "Since") }
    }
    func includes(_ day: DayRecord) -> Bool {
        self == .all || (self == .countdown ? day.kind == .countdown : day.kind == .record)
    }
}

struct DayFilterBar: View {
    @Binding var selection: DayListFilter
    let days: [DayRecord]
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var indicator
    var body: some View {
        HStack(spacing: 4) {
            ForEach(DayListFilter.allCases, id: \.self) { filter in
                Button {
                    guard selection != filter else { return }
                    DayHaptics.play(.selection)
                    withAnimation(reduced ? nil : .easeInOut(duration: 0.22)) { selection = filter }
                } label: {
                    HStack(spacing: 5) {
                        Text(filter.title).dayText(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                        Text(String(days.filter(filter.includes).count)).dayText(.caption).monospacedDigit().opacity(0.6)
                    }.frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selection == filter ? DayDesign.onInk : DayDesign.ink)
                        .background {
                            if selection == filter {
                                Capsule().fill(DayDesign.ink).matchedGeometryEffect(id: "filter", in: indicator)
                            }
                        }.contentShape(Capsule())
                }.buttonStyle(.plain).accessibilityIdentifier("filter-" + filter.rawValue)
                    .accessibilityAddTraits(selection == filter ? .isSelected : [])
            }
        }.padding(4).background(DayDesign.paper, in: Capsule())
    }
}

struct DayFocusCard: View {
    let day: DayRecord
    let now: Date
    let action: () -> Void
    private var value: DayValue? { try? DayCounter.value(for: day, now: now) }
    private var direction: String {
        switch value?.state { case .record: l("已经", "Since"); case .past: l("过去", "Past"); case .countdown: l("还有", "Until"); default: l("这一刻", "This moment") }
    }
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(day.name).dayText(.body).foregroundStyle(DayDesign.ink).lineLimit(1).truncationMode(.tail)
                        Spacer(minLength: 8)
                        DaymarkEmblem().fill(DayDesign.accent).frame(width: 24, height: 22)
                    }
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(direction).dayText(.caption).foregroundStyle(.secondary)
                            if let value {
                                if value.state == .today {
                                    Text(l("就是今天", "Today")).font(.system(size: 20)).foregroundStyle(DayDesign.today).frame(height: 66, alignment: .center)
                                } else {
                                    HStack(alignment: .bottom, spacing: 8) {
                                        PixelDayNumber(text: value.days).fill(DayDesign.ink)
                                            .frame(width: min(240, CGFloat(value.days.reduce(0) { $0 + ($1 == "." ? 3 : 6) } - 1) * 66 / 7), height: 66)
                                        Text(l("天", "DAYS")).dayText(.caption).foregroundStyle(.secondary).padding(.bottom, 2)
                                    }.fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }.padding(20)
                HStack {
                    Text(day.kind == .record ? "DAYS SINCE." : "DAYS UNTIL.")
                        .font(.system(size: 10, weight: .medium, design: .monospaced)).tracking(1.6)
                    Spacer()
                    Text(l("查看日子", "Open day")).dayText(.caption)
                    Image(systemName: "arrow.up.right").font(.system(size: 12))
                }.foregroundStyle(.white).padding(.horizontal, 20).frame(minHeight: 44)
                    .background(DayDesign.accentSolid)
            }
            .background(DayDesign.paper)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(DayDesign.separator, lineWidth: 0.5) }
        }.buttonStyle(DayCardPressStyle()).accessibilityElement(children: .ignore)
            .accessibilityLabel(day.name + ", " + (value?.state == .today ? l("就是今天", "Today") : direction + " " + (value?.days ?? "—") + l(" 天", " days")))
            .accessibilityHint(l("查看详情", "Open details")).accessibilityIdentifier("focus-day")
    }
}

struct DayCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reduced ? 0.985 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
