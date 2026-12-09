//
//  CalendarEventsVC.swift
//  Gate Global
//
//  Calendar screen with Day / Week / Month / List views.
//  Matches Android CalendarEventsActivity + CalendarViews.
//

import UIKit

// MARK: - Date helpers

private enum CalendarDays {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 1 // Sunday
        return c
    }()

    static func startOfDay(_ date: Date) -> Date {
        cal.startOfDay(for: date)
    }

    static func startOfWeek(_ date: Date) -> Date {
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return cal.date(from: comps) ?? date
    }

    static func startOfMonth(_ date: Date) -> Date {
        let comps = cal.dateComponents([.year, .month], from: date)
        return cal.date(from: comps) ?? date
    }

    static func addDays(_ date: Date, _ n: Int) -> Date {
        cal.date(byAdding: .day, value: n, to: date) ?? date
    }

    static func addMonths(_ date: Date, _ n: Int) -> Date {
        cal.date(byAdding: .month, value: n, to: date) ?? date
    }

    static func toApiDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    static func dayNumber(_ date: Date) -> Int {
        cal.component(.day, from: date)
    }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        cal.isDate(a, inSameDayAs: b)
    }

    static func hour(_ date: Date) -> Int {
        cal.component(.hour, from: date)
    }

    static func minute(_ date: Date) -> Int {
        cal.component(.minute, from: date)
    }
}

// MARK: - CalendarOccurrence

private struct CalendarOccurrence {
    let eventId: Int
    let title: String
    let colorHex: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool

    var startHour: Double { Double(CalendarDays.hour(startDate)) + Double(CalendarDays.minute(startDate)) / 60.0 }
    var endHour: Double {
        let h = Double(CalendarDays.hour(endDate)) + Double(CalendarDays.minute(endDate)) / 60.0
        return h <= startHour ? startHour + 1 : h
    }
}

private func buildOccurrences(from items: [CalendarEventItem]) -> [CalendarOccurrence] {
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd"
    let timeFmt = DateFormatter()
    timeFmt.dateFormat = "yyyy-MM-dd HH:mm"

    return items.compactMap { item -> CalendarOccurrence? in
        guard let id = item.id else { return nil }
        let startStr = item.dueDate?.startDate ?? ""
        let endStr = item.dueDate?.endDate ?? startStr
        let startTimeStr = item.dueDate?.startTime ?? "00:00"
        let endTimeStr = item.dueDate?.endTime ?? "23:59"
        let isAllDay = item.dueDate?.isAllDay ?? false

        let startDate: Date
        let endDate: Date
        if isAllDay {
            startDate = fmt.date(from: startStr) ?? Date()
            endDate = fmt.date(from: endStr) ?? startDate
        } else {
            startDate = timeFmt.date(from: "\(startStr) \(startTimeStr)") ?? fmt.date(from: startStr) ?? Date()
            endDate = timeFmt.date(from: "\(endStr) \(endTimeStr)") ?? fmt.date(from: endStr) ?? startDate
        }
        return CalendarOccurrence(
            eventId: id,
            title: item.title ?? "",
            colorHex: item.color ?? "#4A93D2",
            startDate: startDate,
            endDate: endDate,
            isAllDay: isAllDay
        )
    }
}

// MARK: - CalendarEventsVC

class CalendarEventsVC: UIViewController {

    // MARK: - Mode
    private enum Mode { case day, week, month, list }

    // MARK: - Colours
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }

    // MARK: - State
    private let viewModel = CalendarEventsVM()
    private var mode: Mode = .month
    private var anchorDate: Date = Date()
    private var occurrences: [CalendarOccurrence] = []
    private var loadedOnce = false
    private var scopeFilter = EventScopeFilter()

    // MARK: - Init

    init(scope: EventScopeFilter = EventScopeFilter()) {
        self.scopeFilter = scope
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Header UI

    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblCalTitle = UILabel()
    private let btnFilter = UIButton(type: .system)

    // MARK: - Segments

    private let segContainer = UIView()
    private let segDay = UILabel()
    private let segWeek = UILabel()
    private let segMonth = UILabel()
    private let segYear = UILabel()

    // MARK: - Navigation row

    private let navRow = UIView()
    private let btnPrev = UIButton(type: .system)
    private let btnNext = UIButton(type: .system)
    private let btnToday = UIButton(type: .system)
    private let lblNavTitle = UILabel()

    // MARK: - Content

    private let calendarContainer = UIScrollView()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = screenBg
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildUI()
        bindViewModel()
        refresh()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        if loadedOnce { load() }
    }

    // MARK: - Build UI

    private func buildUI() {
        buildHeader()
        buildSegmentBar()
        buildNavRow()
        buildCalendarContainer()
    }

    private func buildHeader() {
        headerView.backgroundColor = tealColor
        view.addSubview(headerView)
        headerView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 56)
        ])

        btnBack.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        btnBack.tintColor = .white
        btnBack.addTarget(self, action: #selector(tappedBack), for: .touchUpInside)

        lblCalTitle.text = "Calendar"
        lblCalTitle.textColor = .white
        lblCalTitle.font = UIFont.boldSystemFont(ofSize: 17)
        lblCalTitle.textAlignment = .center

        btnFilter.setTitle("Filter", for: .normal)
        btnFilter.setTitleColor(goldColor, for: .normal)
        btnFilter.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        btnFilter.addTarget(self, action: #selector(tappedFilter), for: .touchUpInside)

        [btnBack, lblCalTitle, btnFilter].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            btnBack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),
            btnBack.widthAnchor.constraint(equalToConstant: 32),
            btnBack.heightAnchor.constraint(equalToConstant: 32),

            lblCalTitle.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            lblCalTitle.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            btnFilter.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            btnFilter.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14)
        ])
        updateFilterTitle()
    }

    private func buildSegmentBar() {
        segContainer.backgroundColor = .white
        segContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(segContainer)
        NSLayoutConstraint.activate([
            segContainer.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            segContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            segContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            segContainer.heightAnchor.constraint(equalToConstant: 44)
        ])

        let stack = UIStackView(arrangedSubviews: [segDay, segWeek, segMonth, segYear])
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        segContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: segContainer.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: segContainer.bottomAnchor, constant: -6),
            stack.leadingAnchor.constraint(equalTo: segContainer.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: segContainer.trailingAnchor, constant: -12)
        ])

        func setup(_ lbl: UILabel, text: String, tap: Selector) {
            lbl.text = text
            lbl.textAlignment = .center
            lbl.font = UIFont.systemFont(ofSize: 13, weight: .medium)
            lbl.layer.cornerRadius = 8
            lbl.isUserInteractionEnabled = true
            lbl.addGestureRecognizer(UITapGestureRecognizer(target: self, action: tap))
        }

        setup(segDay, text: "Day", tap: #selector(tappedSegDay))
        setup(segWeek, text: "Week", tap: #selector(tappedSegWeek))
        setup(segMonth, text: "Month", tap: #selector(tappedSegMonth))
        setup(segYear, text: "Year", tap: #selector(tappedSegYear))
        updateSegments()
    }

    private func buildNavRow() {
        navRow.backgroundColor = .white
        navRow.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(navRow)
        NSLayoutConstraint.activate([
            navRow.topAnchor.constraint(equalTo: segContainer.bottomAnchor),
            navRow.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            navRow.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            navRow.heightAnchor.constraint(equalToConstant: 48)
        ])

        btnPrev.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        btnPrev.tintColor = tealColor
        btnPrev.addTarget(self, action: #selector(tappedPrev), for: .touchUpInside)

        btnNext.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        btnNext.tintColor = tealColor
        btnNext.addTarget(self, action: #selector(tappedNext), for: .touchUpInside)

        btnToday.setTitle("Today", for: .normal)
        btnToday.setTitleColor(tealColor, for: .normal)
        btnToday.titleLabel?.font = UIFont.systemFont(ofSize: 13)
        btnToday.addTarget(self, action: #selector(tappedToday), for: .touchUpInside)

        lblNavTitle.textAlignment = .center
        lblNavTitle.font = UIFont.boldSystemFont(ofSize: 15)
        lblNavTitle.textColor = UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1)

        [btnPrev, btnNext, btnToday, lblNavTitle].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            navRow.addSubview($0)
        }
        NSLayoutConstraint.activate([
            btnPrev.leadingAnchor.constraint(equalTo: navRow.leadingAnchor, constant: 16),
            btnPrev.centerYAnchor.constraint(equalTo: navRow.centerYAnchor),
            btnPrev.widthAnchor.constraint(equalToConstant: 32),
            btnPrev.heightAnchor.constraint(equalToConstant: 32),

            btnNext.leadingAnchor.constraint(equalTo: btnPrev.trailingAnchor, constant: 8),
            btnNext.centerYAnchor.constraint(equalTo: navRow.centerYAnchor),
            btnNext.widthAnchor.constraint(equalToConstant: 32),
            btnNext.heightAnchor.constraint(equalToConstant: 32),

            lblNavTitle.centerXAnchor.constraint(equalTo: navRow.centerXAnchor),
            lblNavTitle.centerYAnchor.constraint(equalTo: navRow.centerYAnchor),

            btnToday.trailingAnchor.constraint(equalTo: navRow.trailingAnchor, constant: -16),
            btnToday.centerYAnchor.constraint(equalTo: navRow.centerYAnchor)
        ])
        updateNavTitle()
    }

    private func buildCalendarContainer() {
        calendarContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(calendarContainer)
        NSLayoutConstraint.activate([
            calendarContainer.topAnchor.constraint(equalTo: navRow.bottomAnchor),
            calendarContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            calendarContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            calendarContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // MARK: - Load & Refresh

    private func refresh() {
        updateSegments()
        updateNavTitle()
        load()
    }

    private func load() {
        let from: Date
        let to: Date
        switch mode {
        case .day:
            from = CalendarDays.startOfDay(anchorDate)
            to = from
        case .week:
            from = CalendarDays.startOfWeek(anchorDate)
            to = CalendarDays.addDays(from, 6)
        case .month:
            let monthStart = CalendarDays.startOfMonth(anchorDate)
            from = CalendarDays.startOfWeek(monthStart)
            to = CalendarDays.addDays(from, 41)
        case .list:
            from = CalendarDays.startOfMonth(anchorDate)
            to = CalendarDays.addDays(CalendarDays.addMonths(from, 1), -1)
        }
        viewModel.load(
            from: CalendarDays.toApiDate(from),
            to: CalendarDays.toApiDate(to),
            filter: scopeFilter
        )
    }

    private func render() {
        calendarContainer.subviews.forEach { $0.removeFromSuperview() }
        let view: UIView
        switch mode {
        case .month: view = buildMonthView()
        case .list:  view = buildListView()
        case .week:  view = buildTimeGrid(days: (0..<7).map { CalendarDays.addDays(CalendarDays.startOfWeek(anchorDate), $0) })
        case .day:   view = buildTimeGrid(days: [CalendarDays.startOfDay(anchorDate)])
        }
        view.translatesAutoresizingMaskIntoConstraints = false
        calendarContainer.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: calendarContainer.topAnchor),
            view.leadingAnchor.constraint(equalTo: calendarContainer.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: calendarContainer.trailingAnchor),
            view.bottomAnchor.constraint(equalTo: calendarContainer.bottomAnchor),
            view.widthAnchor.constraint(equalTo: calendarContainer.widthAnchor)
        ])
    }

    // MARK: - Month View

    private func buildMonthView() -> UIView {
        let container = UIView()
        container.backgroundColor = screenBg

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 1
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8)
        ])

        // Day headers: Sun Mon Tue Wed Thu Fri Sat
        let dayHeaders = UIStackView()
        dayHeaders.axis = .horizontal
        dayHeaders.distribution = .fillEqually
        let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        for name in dayNames {
            let lbl = UILabel()
            lbl.text = name
            lbl.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
            lbl.textColor = UIColor(red: 0.502, green: 0.502, blue: 0.502, alpha: 1)
            lbl.textAlignment = .center
            dayHeaders.addArrangedSubview(lbl)
        }
        stack.addArrangedSubview(dayHeaders)

        // Build 6 weeks
        let monthStart = CalendarDays.startOfMonth(anchorDate)
        var current = CalendarDays.startOfWeek(monthStart)
        let anchorYear = CalendarDays.cal.component(.year, from: anchorDate)
        let anchorMonth = CalendarDays.cal.component(.month, from: anchorDate)

        func isInCurrentMonth(_ d: Date) -> Bool {
            CalendarDays.cal.component(.year, from: d) == anchorYear &&
            CalendarDays.cal.component(.month, from: d) == anchorMonth
        }

        for _ in 0..<6 {
            let weekRow = UIStackView()
            weekRow.axis = .horizontal
            weekRow.distribution = .fillEqually
            weekRow.heightAnchor.constraint(equalToConstant: 72).isActive = true

            for _ in 0..<7 {
                let dayView = buildMonthDayCell(for: current, inCurrentMonth: isInCurrentMonth(current))
                weekRow.addArrangedSubview(dayView)
                current = CalendarDays.addDays(current, 1)
            }
            stack.addArrangedSubview(weekRow)
        }

        // Set height dynamically
        let targetHeight = 8 + 20 + 1 * 7 + 72 * 6 + 8
        container.heightAnchor.constraint(greaterThanOrEqualToConstant: CGFloat(targetHeight)).isActive = true
        return container
    }

    private func buildMonthDayCell(for date: Date, inCurrentMonth: Bool) -> UIView {
        let cell = UIView()
        cell.backgroundColor = .white
        cell.layer.borderWidth = 0.5
        cell.layer.borderColor = UIColor(white: 0.9, alpha: 1).cgColor

        let dayLbl = UILabel()
        dayLbl.text = "\(CalendarDays.dayNumber(date))"
        dayLbl.font = UIFont.systemFont(ofSize: 13)
        dayLbl.textColor = inCurrentMonth ? UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1) : UIColor.lightGray
        dayLbl.textAlignment = .center
        dayLbl.translatesAutoresizingMaskIntoConstraints = false

        // Highlight today
        if CalendarDays.isSameDay(date, Date()) {
            dayLbl.backgroundColor = tealColor
            dayLbl.textColor = .white
            dayLbl.layer.cornerRadius = 12
            dayLbl.layer.masksToBounds = true
        }

        cell.addSubview(dayLbl)
        NSLayoutConstraint.activate([
            dayLbl.topAnchor.constraint(equalTo: cell.topAnchor, constant: 4),
            dayLbl.centerXAnchor.constraint(equalTo: cell.centerXAnchor),
            dayLbl.widthAnchor.constraint(equalToConstant: 24),
            dayLbl.heightAnchor.constraint(equalToConstant: 24)
        ])

        // Dots for events on this day
        let dayOccs = occurrences.filter { CalendarDays.isSameDay($0.startDate, date) }
        if !dayOccs.isEmpty {
            let dotsRow = UIStackView()
            dotsRow.axis = .horizontal
            dotsRow.spacing = 2
            dotsRow.alignment = .center
            dotsRow.translatesAutoresizingMaskIntoConstraints = false
            cell.addSubview(dotsRow)
            NSLayoutConstraint.activate([
                dotsRow.topAnchor.constraint(equalTo: dayLbl.bottomAnchor, constant: 4),
                dotsRow.centerXAnchor.constraint(equalTo: cell.centerXAnchor)
            ])
            for occ in dayOccs.prefix(3) {
                let dot = UIView()
                dot.backgroundColor = hexColor(occ.colorHex)
                dot.layer.cornerRadius = 3
                dot.widthAnchor.constraint(equalToConstant: 6).isActive = true
                dot.heightAnchor.constraint(equalToConstant: 6).isActive = true
                dotsRow.addArrangedSubview(dot)
            }

            // Events as chips (up to 2)
            var prevView: UIView = dotsRow
            for occ in dayOccs.prefix(2) {
                let chip = buildEventChip(occ: occ, compact: true)
                chip.translatesAutoresizingMaskIntoConstraints = false
                cell.addSubview(chip)
                NSLayoutConstraint.activate([
                    chip.topAnchor.constraint(equalTo: prevView.bottomAnchor, constant: 2),
                    chip.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2),
                    chip.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2),
                    chip.heightAnchor.constraint(equalToConstant: 14)
                ])
                prevView = chip
            }
        }

        // Tap to jump to day view
        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedMonthDay(_:)))
        cell.isUserInteractionEnabled = true
        cell.addGestureRecognizer(tap)
        cell.tag = Int(date.timeIntervalSince1970)

        return cell
    }

    private func buildEventChip(occ: CalendarOccurrence, compact: Bool) -> UIView {
        let chip = UIView()
        chip.backgroundColor = hexColor(occ.colorHex).withAlphaComponent(0.85)
        chip.layer.cornerRadius = compact ? 2 : 4
        chip.clipsToBounds = true

        let lbl = UILabel()
        lbl.text = occ.title
        lbl.font = UIFont.systemFont(ofSize: compact ? 9 : 11)
        lbl.textColor = .white
        lbl.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(lbl)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 2),
            lbl.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -2),
            lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor)
        ])

        chip.isUserInteractionEnabled = true
        chip.tag = occ.eventId
        chip.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tappedEvent(_:))))
        return chip
    }

    // MARK: - List View

    private func buildListView() -> UIView {
        let scroll = UIScrollView()
        scroll.backgroundColor = screenBg

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])

        // Group by day
        var dayGroups: [(Date, [CalendarOccurrence])] = []
        var seen: [String] = []
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"

        for occ in occurrences.sorted(by: { $0.startDate < $1.startDate }) {
            let key = fmt.string(from: occ.startDate)
            if let idx = dayGroups.firstIndex(where: { fmt.string(from: $0.0) == key }) {
                dayGroups[idx].1.append(occ)
            } else if !seen.contains(key) {
                dayGroups.append((occ.startDate, [occ]))
                seen.append(key)
            }
        }

        if dayGroups.isEmpty {
            let lbl = UILabel()
            lbl.text = "No events this month"
            lbl.textAlignment = .center
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = .lightGray
            stack.addArrangedSubview(lbl)
        } else {
            let dayFmt = DateFormatter()
            dayFmt.dateFormat = "EEEE, MMM d"
            for (day, dayOccs) in dayGroups {
                let header = UILabel()
                header.text = dayFmt.string(from: day)
                header.font = UIFont.boldSystemFont(ofSize: 13)
                header.textColor = tealColor
                stack.addArrangedSubview(header)
                for occ in dayOccs {
                    stack.addArrangedSubview(buildListEventRow(occ: occ))
                }
            }
        }
        return scroll
    }

    private func buildListEventRow(occ: CalendarOccurrence) -> UIView {
        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 8

        let colorBar = UIView()
        colorBar.backgroundColor = hexColor(occ.colorHex)
        colorBar.layer.cornerRadius = 3
        colorBar.translatesAutoresizingMaskIntoConstraints = false
        colorBar.widthAnchor.constraint(equalToConstant: 4).isActive = true

        let titleLbl = UILabel()
        titleLbl.text = occ.title
        titleLbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        titleLbl.textColor = UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1)
        titleLbl.translatesAutoresizingMaskIntoConstraints = false

        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "h:mm a"
        let timeLbl = UILabel()
        timeLbl.text = occ.isAllDay ? "All day" : "\(timeFmt.string(from: occ.startDate)) – \(timeFmt.string(from: occ.endDate))"
        timeLbl.font = UIFont.systemFont(ofSize: 12)
        timeLbl.textColor = .lightGray
        timeLbl.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(colorBar)
        card.addSubview(titleLbl)
        card.addSubview(timeLbl)
        NSLayoutConstraint.activate([
            card.heightAnchor.constraint(greaterThanOrEqualToConstant: 52),
            colorBar.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
            colorBar.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            colorBar.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
            titleLbl.leadingAnchor.constraint(equalTo: colorBar.trailingAnchor, constant: 10),
            titleLbl.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            titleLbl.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            timeLbl.leadingAnchor.constraint(equalTo: titleLbl.leadingAnchor),
            timeLbl.trailingAnchor.constraint(equalTo: titleLbl.trailingAnchor),
            timeLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 2),
            timeLbl.bottomAnchor.constraint(lessThanOrEqualTo: card.bottomAnchor, constant: -10)
        ])

        card.isUserInteractionEnabled = true
        card.tag = occ.eventId
        card.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tappedEvent(_:))))
        return card
    }

    // MARK: - Time Grid (Day / Week)

    private func buildTimeGrid(days: [Date]) -> UIView {
        let hourHeight: CGFloat = 60
        let headerHeight: CGFloat = 40
        let timeColWidth: CGFloat = 50
        let totalHours = 24
        let contentHeight = hourHeight * CGFloat(totalHours) + headerHeight

        let scroll = UIScrollView()
        scroll.backgroundColor = .white

        let content = UIView()
        content.backgroundColor = .white
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        let colWidth = (UIScreen.main.bounds.width - timeColWidth) / CGFloat(days.count)

        // Day headers
        let dayFmt = DateFormatter()
        dayFmt.dateFormat = days.count == 1 ? "EEEE\nMMM d" : "EEE\nd"
        for (i, day) in days.enumerated() {
            let lbl = UILabel()
            lbl.text = dayFmt.string(from: day)
            lbl.textAlignment = .center
            lbl.font = UIFont.systemFont(ofSize: 11)
            lbl.numberOfLines = 2
            lbl.textColor = CalendarDays.isSameDay(day, Date()) ? tealColor : UIColor(red: 0.502, green: 0.502, blue: 0.502, alpha: 1)
            lbl.frame = CGRect(x: timeColWidth + colWidth * CGFloat(i), y: 0, width: colWidth, height: headerHeight)
            content.addSubview(lbl)
        }

        // Hour lines and labels
        for h in 0...totalHours {
            let y = headerHeight + hourHeight * CGFloat(h)

            let line = UIView()
            line.backgroundColor = UIColor(white: 0.90, alpha: 1)
            line.frame = CGRect(x: timeColWidth, y: y, width: UIScreen.main.bounds.width - timeColWidth, height: 0.5)
            content.addSubview(line)

            if h < totalHours {
                let timeLbl = UILabel()
                let hour12 = h == 0 ? 12 : (h > 12 ? h - 12 : h)
                let ampm = h < 12 ? "AM" : "PM"
                timeLbl.text = "\(hour12) \(ampm)"
                timeLbl.font = UIFont.systemFont(ofSize: 10)
                timeLbl.textColor = .lightGray
                timeLbl.textAlignment = .right
                timeLbl.frame = CGRect(x: 2, y: y + 2, width: timeColWidth - 6, height: 14)
                content.addSubview(timeLbl)
            }
        }

        // Vertical column separators
        for i in 0...days.count {
            let x = timeColWidth + colWidth * CGFloat(i)
            let sep = UIView()
            sep.backgroundColor = UIColor(white: 0.90, alpha: 1)
            sep.frame = CGRect(x: x, y: headerHeight, width: 0.5, height: hourHeight * CGFloat(totalHours))
            content.addSubview(sep)
        }

        // Events
        for (colIdx, day) in days.enumerated() {
            let dayOccs = occurrences.filter { CalendarDays.isSameDay($0.startDate, day) }
            for occ in dayOccs {
                let top = headerHeight + hourHeight * CGFloat(occ.startHour)
                let height = max(hourHeight * CGFloat(occ.endHour - occ.startHour), 24)
                let chip = UIView()
                chip.backgroundColor = hexColor(occ.colorHex).withAlphaComponent(0.85)
                chip.layer.cornerRadius = 4
                chip.frame = CGRect(x: timeColWidth + colWidth * CGFloat(colIdx) + 2, y: top,
                                    width: colWidth - 4, height: height)

                let lbl = UILabel()
                lbl.text = occ.title
                lbl.font = UIFont.systemFont(ofSize: 10)
                lbl.textColor = .white
                lbl.numberOfLines = 2
                lbl.frame = CGRect(x: 3, y: 2, width: chip.frame.width - 6, height: chip.frame.height - 4)
                chip.addSubview(lbl)

                chip.isUserInteractionEnabled = true
                chip.tag = occ.eventId
                chip.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tappedEvent(_:))))
                content.addSubview(chip)
            }
        }

        // Set total content size
        let totalWidth = timeColWidth + colWidth * CGFloat(days.count)
        content.widthAnchor.constraint(equalToConstant: totalWidth).isActive = true
        content.heightAnchor.constraint(equalToConstant: contentHeight).isActive = true

        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: scroll.topAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.bottomAnchor)
        ])

        // Scroll to 8 AM by default
        DispatchQueue.main.async {
            scroll.setContentOffset(CGPoint(x: 0, y: headerHeight + hourHeight * 7), animated: false)
        }

        return scroll
    }

    // MARK: - Actions

    @objc private func tappedBack() { navigationController?.popViewController(animated: true) }

    @objc private func tappedFilter() {
        let alert = UIAlertController(title: "Filter", message: "Filter by scope", preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Clear Filter", style: .default) { [weak self] _ in
            self?.scopeFilter = EventScopeFilter()
            self?.updateFilterTitle()
            self?.load()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func tappedSegDay()   { mode = .day;   refresh() }
    @objc private func tappedSegWeek()  { mode = .week;  refresh() }
    @objc private func tappedSegMonth() { mode = .month; refresh() }
    @objc private func tappedSegYear()  { mode = .list;  refresh() }

    @objc private func tappedPrev() {
        switch mode {
        case .day:   anchorDate = CalendarDays.addDays(anchorDate, -1)
        case .week:  anchorDate = CalendarDays.addDays(anchorDate, -7)
        case .month, .list: anchorDate = CalendarDays.addMonths(anchorDate, -1)
        }
        refresh()
    }

    @objc private func tappedNext() {
        switch mode {
        case .day:   anchorDate = CalendarDays.addDays(anchorDate, 1)
        case .week:  anchorDate = CalendarDays.addDays(anchorDate, 7)
        case .month, .list: anchorDate = CalendarDays.addMonths(anchorDate, 1)
        }
        refresh()
    }

    @objc private func tappedToday() {
        anchorDate = Date()
        refresh()
    }

    @objc private func tappedMonthDay(_ sender: UITapGestureRecognizer) {
        guard let view = sender.view else { return }
        let ts = TimeInterval(view.tag)
        anchorDate = Date(timeIntervalSince1970: ts)
        mode = .day
        refresh()
    }

    @objc private func tappedEvent(_ sender: UITapGestureRecognizer) {
        guard let view = sender.view else { return }
        let eventId = view.tag
        let vc = CreateEventVC(mode: .detail(eventId: eventId))
        navigationController?.pushViewController(vc, animated: true)
    }

    // MARK: - ViewModel Binding

    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] items in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.loadedOnce = true
                self.occurrences = buildOccurrences(from: items)
                self.render()
            }
        }
        viewModel.onError = { [weak self] msg in
            DispatchQueue.main.async {
                self?.showToast(msg)
            }
        }
    }

    // MARK: - UI Updates

    private func updateSegments() {
        let segs = [segDay, segWeek, segMonth, segYear]
        let modes: [Mode] = [.day, .week, .month, .list]
        for (seg, m) in zip(segs, modes) {
            let isSelected = m == mode
            seg.backgroundColor = isSelected ? tealColor : UIColor.clear
            seg.textColor = isSelected ? .white : UIColor(red: 0.502, green: 0.502, blue: 0.502, alpha: 1)
        }
    }

    private func updateNavTitle() {
        let fmt = DateFormatter()
        switch mode {
        case .day:
            fmt.dateFormat = "EEEE, MMM d yyyy"
        case .week:
            let start = CalendarDays.startOfWeek(anchorDate)
            let end = CalendarDays.addDays(start, 6)
            let sf = DateFormatter(); sf.dateFormat = "MMM d"
            let ef = DateFormatter(); ef.dateFormat = "d, yyyy"
            lblNavTitle.text = "\(sf.string(from: start)) – \(ef.string(from: end))"
            return
        case .month, .list:
            fmt.dateFormat = "MMMM yyyy"
        }
        lblNavTitle.text = fmt.string(from: anchorDate)
    }

    private func updateFilterTitle() {
        let count = [scopeFilter.pathId, scopeFilter.trackId, scopeFilter.destinationId].compactMap { $0 }.count
        btnFilter.setTitle(count > 0 ? "Filter (\(count))" : "Filter", for: .normal)
    }

    // MARK: - Toast

    private func showToast(_ message: String) {
        let toast = UILabel()
        toast.text = message
        toast.textAlignment = .center
        toast.font = UIFont.systemFont(ofSize: 14)
        toast.textColor = .white
        toast.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        toast.layer.cornerRadius = 20
        toast.clipsToBounds = true
        toast.numberOfLines = 0
        view.addSubview(toast)
        toast.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            toast.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            toast.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            toast.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            toast.heightAnchor.constraint(greaterThanOrEqualToConstant: 40)
        ])
        UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut) { toast.alpha = 0 } completion: { _ in toast.removeFromSuperview() }
    }

    // MARK: - Color helper

    private func hexColor(_ hex: String) -> UIColor {
        var h = hex.trimmingCharacters(in: .alphanumerics.inverted)
        if h.count == 6 { h = "FF" + h }
        guard let val = UInt64(h, radix: 16) else { return .systemBlue }
        return UIColor(
            red: CGFloat((val & 0xFF0000) >> 16) / 255,
            green: CGFloat((val & 0x00FF00) >> 8) / 255,
            blue: CGFloat(val & 0x0000FF) / 255,
            alpha: 1.0
        )
    }
}
