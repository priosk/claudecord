import Foundation

// 화면이나 PhotoKit에 의존하지 않는 순수 날짜 계산. 3단계의 인쇄용 달력도 이 파일을 그대로 쓴다.

extension Calendar {
    /// 기기 달력 설정(불기·일본력 등)과 무관하게 항상 양력, 일요일 시작으로 계산한다.
    static var baby: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.firstWeekday = 1
        return calendar
    }
}

/// 달력의 하루. 시각을 버리고 연·월·일만 갖는다.
struct DayKey: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    var monthKey: MonthKey { MonthKey(year: year, month: month) }

    static func < (a: DayKey, b: DayKey) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}

/// 달력의 한 달.
struct MonthKey: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int

    /// n개월 이동. 음수면 과거로 간다.
    func adding(_ months: Int) -> MonthKey {
        let index = year * 12 + (month - 1) + months
        return MonthKey(year: index / 12, month: index % 12 + 1)
    }

    /// 7열 달력의 칸 목록. 1일 앞과 말일 뒤의 빈칸은 nil이며, 개수는 항상 7의 배수다.
    func gridDays(calendar: Calendar) -> [DayKey?] {
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1))!
        let dayCount = calendar.range(of: .day, in: .month, for: first)!.count
        let weekday = calendar.component(.weekday, from: first)
        let leading = (weekday - calendar.firstWeekday + 7) % 7

        var cells: [DayKey?] = Array(repeating: nil, count: leading)
        cells += (1...dayCount).map { DayKey(year: year, month: month, day: $0) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    static func < (a: MonthKey, b: MonthKey) -> Bool {
        (a.year, a.month) < (b.year, b.month)
    }
}

/// 촬영일 기준으로 묶는다. 하루 안에서는 이른 시각이 먼저 오고, 촬영일이 없는 항목은 따로 돌려준다.
func groupByDay<Item>(
    _ items: [Item],
    calendar: Calendar,
    date: (Item) -> Date?
) -> (days: [DayKey: [Item]], undated: [Item]) {
    var dated: [(date: Date, item: Item)] = []
    var undated: [Item] = []
    for item in items {
        if let value = date(item) {
            dated.append((value, item))
        } else {
            undated.append(item)
        }
    }
    dated.sort { $0.date < $1.date }

    var days: [DayKey: [Item]] = [:]
    for entry in dated {
        days[DayKey(entry.date, calendar: calendar), default: []].append(entry.item)
    }
    return (days, undated)
}
