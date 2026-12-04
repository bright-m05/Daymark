import SwiftUI

/// The wheel edits a temporary value; dismissal never commits accidentally.
struct DayDateSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var date: Date
    let timeOnly: Bool
    let lunar: Bool
    let annual: Bool
    let commit: (Date) -> Void
    init(initialDate: Date, timeOnly: Bool, lunar: Bool, annual: Bool, commit: @escaping (Date) -> Void) {
        _date = State(initialValue: initialDate)
        self.timeOnly = timeOnly; self.lunar = lunar; self.annual = annual; self.commit = commit
    }
    var body: some View {
        VStack(spacing: 12) {
            DayTopBar {
                Button(l("取消", "Cancel")) { dismiss() }.accessibilityIdentifier("date-cancel")
            } trailing: {
                Button(l("完成", "Done")) { commit(date); dismiss() }.fontWeight(.semibold).accessibilityIdentifier("date-done")
            }
            Text(timeOnly ? l("选择时间", "Choose time") : l("选择日期", "Choose date"))
                .dayText(.body).accessibilityAddTraits(.isHeader)
            DatePicker("", selection: $date, displayedComponents: timeOnly ? .hourAndMinute : .date)
                .datePickerStyle(.wheel).labelsHidden()
                .environment(\.calendar, Calendar(identifier: !timeOnly && lunar ? .chinese : .gregorian))
            if !timeOnly && lunar && annual {
                Text(l("闰月不存在时使用同名常规月份；没有三十时使用月末。", "Uses the regular month when a leap month is absent, and the last day for short months."))
                    .dayText(.caption).foregroundStyle(.secondary).padding(.horizontal, DayDesign.spacing)
            }
            Spacer(minLength: 0)
        }.padding(.top, 12).background(DayDesign.canvas)
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(390)]).presentationDragIndicator(.visible)
    }
}
