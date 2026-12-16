//
//  CreateEventVC.swift
//  Gate Global
//

import UIKit
import UniformTypeIdentifiers

enum CreateEventMode {
    case create(targetType: String?, targetId: Int?, pathName: String?, trackName: String?, destinationName: String?)
    case detail(eventId: Int)
}

// MARK: - Vote Draft Models

private struct VoteOptionDraft {
    var id: Int?
    var label: String
}

private struct VoteQuestionDraft {
    var id: Int?
    var question: String
    var allowMultiple: Bool
    var dontShowResults: Bool = false
    var options: [VoteOptionDraft]
    var localExternalFiles: [(tag: Int, file: MultipartFile)] = []
    var vaultAttachments: [(id: Int, name: String)] = []
}

// MARK: - CreateEventVC

class CreateEventVC: UIViewController {

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }
    private var cardBg: UIColor { .white }
    private var fieldBg: UIColor { .white } // matches Android bg_edittext: white fill
    private var grayText: UIColor { UIColor(red: 0.502, green: 0.502, blue: 0.502, alpha: 1.0) }
    private var darkText: UIColor { UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1.0) }

    // MARK: - Mode & ViewModel
    private let mode: CreateEventMode
    private let viewModel = CreateEventVM()

    // MARK: - Form State
    private var eventType: String = "Meeting"
    private var selectedColorHex: String = "#4A93D2"
    private var selectedColorKey: String?
    private var colorPickerOverlay: UIView?
    private var providerPickerOverlay: UIView?
    private var repeatPickerOverlay: UIView?
    private var alertPickerOverlay: UIView?
    private var alertPickerIsSecond = false
    private weak var alertAnchorView: UIView?
    private weak var secondAlertAnchorView: UIView?
    private var meetingProvider: String = "Custom Link"
    private var isAllDay: Bool = false
    private var startDate: Date?
    private var endDate: Date?
    private var startTime: Date?
    private var endTime: Date?
    private var selectedRepeat: String = "Never"
    private var selectedRepeatId: String = "never"

    // Custom Repeat
    private enum CustomRepeatFreq {
        case daily, weekly, monthly, yearly
        var label: String {
            switch self { case .daily: return "Daily"; case .weekly: return "Weekly"
                case .monthly: return "Monthly"; case .yearly: return "Yearly" }
        }
        var unit: String {
            switch self { case .daily: return "Day"; case .weekly: return "Week"
                case .monthly: return "Month"; case .yearly: return "Year" }
        }
        var apiKey: String {
            switch self { case .daily: return "daily"; case .weekly: return "weekly"
                case .monthly: return "monthly"; case .yearly: return "yearly" }
        }
    }
    private struct CustomRepeatRule {
        var frequency: CustomRepeatFreq = .weekly
        var interval: Int = 1
        var weeklyDays: Set<Int> = []
        var monthlyMode: MonthlyMode = .each
        var monthlyDays: Set<Int> = []
        var monthlyOrdinal: Int = 0
        var monthlyWeekday: Int = 0
        var yearlyMonths: Set<Int> = []
    }
    private var selectedCustomRepeat: CustomRepeatRule?
    private var customRepeatFreq: CustomRepeatFreq = .weekly
    private var customRepeatInterval: Int = 1
    private var customRepeatWeeklyDays: Set<Int> = []
    private weak var repeatOptionsSheet: UIView?
    private var repeatOptionsSheetBottomConstraint: NSLayoutConstraint?
    private weak var repeatEveryField: UITextField?
    private weak var repeatEveryUnitLbl: UILabel?
    private weak var repeatWeekDayStack: UIStackView?
    private weak var repeatFreqBtn: UIButton?
    private var repeatFreqOverlay: UIView?
    private var repeatWeekDayBtns: [UIButton] = []
    // Monthly
    private enum MonthlyMode { case each, onThe }
    private var customRepeatMonthlyMode: MonthlyMode = .each
    private var customRepeatMonthlyDays: Set<Int> = []
    private var customRepeatMonthlyOrdinal: Int = 0   // 0-4: First/Second/Third/Fourth/Last
    private var customRepeatMonthlyWeekday: Int = 0   // 0-6: Sun-Sat
    private weak var repeatEachBtn: UIButton?
    private weak var repeatOnTheBtn: UIButton?
    private weak var repeatEachCircle: UIView?
    private weak var repeatEachLabel: UILabel?
    private weak var repeatOnTheCircle: UIView?
    private weak var repeatOnTheLabel: UILabel?
    private weak var repeatMonthlyEachGrid: UIView?
    private weak var repeatMonthlyOnTheRow: UIView?
    private weak var repeatOrdinalBtn: UIButton?
    private weak var repeatWeekdayPickerBtn: UIButton?
    private var repeatMonthDayBtns: [UIButton] = []
    private var repeatOrdinalOverlay: UIView?
    private var repeatWeekdayPickerOverlay: UIView?
    private var repeatSmallPopupCallback: ((Int) -> Void)?
    // Yearly
    private var customRepeatYearlyMonths: Set<Int> = []
    private weak var repeatYearlyGrid: UIView?
    private var repeatMonthBtns: [UIButton] = []
    // Section containers (shown/hidden per frequency)
    private weak var repeatWeeklySection: UIView?
    private weak var repeatMonthlySection: UIView?
    private weak var repeatYearlySection: UIView?
    private var selectedAlert: String = "None"
    private var selectedAlertId: String = "none"
    private var selectedSecondAlert: String = "None"
    private var selectedSecondAlertId: String = "none"
    private var externalEmails: [String] = []
    private var assignedUsers: [(id: Int, name: String)] = []
    private var isFormEditable: Bool = true  // tracks edit vs view-only mode

    // API-driven data
    private var colorTags: [ColorTag] = []
    private var repeatOptions: [RepeatItem] = []
    private var alertOptions: [AlertItem] = []
    private var loadedDetail: EventDetailFull?

    // Vote
    private var voteQuestions: [VoteQuestionDraft] = []

    // Vote Schedule
    private var voteScheduleStart: Date?
    private var voteScheduleEnd: Date?

    // Tracks which question's file picker is open (nil = event-level attachment)
    private var currentQuestionFilePickerIndex: Int?

    // Attachments — server-saved (detail mode, loaded from API)
    private var externalAttachmentIds: [Int] = []
    private var vaultAttachmentIds: [Int] = []
    private var eventPathId: Int?          // resolved from scope
    private var eventTrackId: Int?
    private var eventDestinationId: Int?

    // Locally picked files (not yet uploaded — sent in create/update POST)
    private var selectedExternalFiles: [(tag: Int, file: MultipartFile)] = []
    private var nextLocalFileTag = 10_000

    // MARK: - Header
    private let headerView = UIView()
    private let btnBack = UIButton(type: .custom)
    private let lblTitle = UILabel()
    private let btnSave = UIButton(type: .custom)

    // MARK: - Scroll
    private let scrollView = UIScrollView()
    private let scrollContent = UIView()

    // MARK: - Event Type Radio Buttons
    private let eventTypeStack = UIStackView()
    private var eventTypeButtons: [UIButton] = []

    // MARK: - Event Name & Color
    private let txtEventName = UITextField()
    private let btnColor = UIButton(type: .system)
    private let viewColorDot = UIView()

    // MARK: - Meeting fields
    private let meetingFieldsCard = UIView()
    private let txtMeetingLink = UITextField()
    private let btnProvider = UIButton(type: .system)
    private let provIconBadge = UIView()
    private let provIconImage = UIImageView()
    private let lblProviderName = UILabel()
    private let txtLocation = UITextField()

    // MARK: - Vote Description
    private let voteDescCard = UIView()
    private let tvDescription = UITextView()

    // MARK: - Vote Questions
    private let voteQuestionsCard = UIView()
    private let voteQuestionsStack = UIStackView()

    // MARK: - Due Date
    private let btnStartDate = UIButton(type: .system)
    private let btnStartTime = UIButton(type: .system)
    private let btnEndDate = UIButton(type: .system)
    private let btnEndTime = UIButton(type: .system)
    private let switchAllDay = UISwitch()
    private let btnRepeat = UIButton(type: .system)
    private weak var repeatAnchorView: UIView?

    // MARK: - Vote Schedule
    private let voteScheduleCard = UIView()
    private let btnVoteStartDate = UIButton(type: .system)
    private let btnVoteStartTime = UIButton(type: .system)
    private let btnVoteEndDate = UIButton(type: .system)
    private let btnVoteEndTime = UIButton(type: .system)
    private weak var voteScheduleSectionHeader: UIView?
    private weak var addQuestionPillView: UIView?
    private weak var dueDateLabel: UIView?
    private weak var dueDateCardView: UIView?
    private weak var attachmentSectionHeader: UIView?
    private weak var attachmentSectionCard: UIView?

    // MARK: - Alerts
    private let btnAlert = UIButton(type: .system)
    private let btnSecondAlert = UIButton(type: .system)

    // MARK: - External Emails
    private let txtExternalEmail = UITextField()
    private let emailChipsStack = UIStackView()

    // MARK: - Assign Users
    private let usersGridStack = UIStackView()
    private weak var addUserBtnWrapper: UIView?

    // MARK: - Attachment
    private let externalAttachmentsStack = UIStackView()
    private let vaultAttachmentsStack = UIStackView()

    // MARK: - Location Autocomplete
    private var placeSuggestions: [PlacePrediction] = []
    private var selectedPlace: PlaceDetails?
    private var searchTimer: Timer?
    private let locationDropdownTable = UITableView()
    private var locationDropdownTop: NSLayoutConstraint?
    private var locationDropdownHeight: NSLayoutConstraint?

    // MARK: - Init
    init(mode: CreateEventMode) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = screenBg
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildUI()
        setupLocationAutocomplete()
        bindViewModel()
        viewModel.fetchColorTags()
        viewModel.fetchLookups()
        if case .detail(let eventId) = mode {
            viewModel.fetchEventDetail(eventId: eventId)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: - Location Autocomplete Setup

    private func setupLocationAutocomplete() {
        txtLocation.addTarget(self, action: #selector(locationTextChanged), for: .editingChanged)
        txtLocation.addTarget(self, action: #selector(locationEditingEnded), for: .editingDidEndOnExit)

        locationDropdownTable.register(UITableViewCell.self, forCellReuseIdentifier: "PlaceCell")
        locationDropdownTable.delegate = self
        locationDropdownTable.dataSource = self
        locationDropdownTable.layer.cornerRadius = 8
        locationDropdownTable.layer.borderWidth = 1
        locationDropdownTable.layer.borderColor = UIColor(white: 0.80, alpha: 1).cgColor
        locationDropdownTable.isHidden = true
        locationDropdownTable.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(locationDropdownTable)

        let top = locationDropdownTable.topAnchor.constraint(equalTo: view.topAnchor, constant: 0)
        let height = locationDropdownTable.heightAnchor.constraint(equalToConstant: 0)
        locationDropdownTop = top
        locationDropdownHeight = height
        NSLayoutConstraint.activate([
            locationDropdownTable.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            locationDropdownTable.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            top,
            height
        ])
    }

    @objc private func locationTextChanged() {
        selectedPlace = nil
        searchTimer?.invalidate()
        guard let text = txtLocation.text, !text.isEmpty else {
            hideLocationDropdown()
            return
        }
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            self?.viewModel.searchPlaces(query: text)
        }
    }

    @objc private func locationEditingEnded() {
        hideLocationDropdown()
    }

    private func showLocationDropdown() {
        guard !placeSuggestions.isEmpty else { hideLocationDropdown(); return }
        // Convert txtLocation frame to main view coordinates
        let fieldFrame = txtLocation.convert(txtLocation.bounds, to: view)
        let dropdownTop = fieldFrame.maxY + 4
        let rowHeight: CGFloat = 48
        let maxHeight: CGFloat = rowHeight * 4
        let contentHeight = CGFloat(placeSuggestions.count) * rowHeight
        locationDropdownTop?.constant = dropdownTop
        locationDropdownHeight?.constant = min(contentHeight, maxHeight)
        locationDropdownTable.isHidden = false
        locationDropdownTable.reloadData()
        view.bringSubviewToFront(locationDropdownTable)
    }

    private func hideLocationDropdown() {
        locationDropdownTable.isHidden = true
        placeSuggestions = []
    }

    // MARK: - Build UI
    private func buildUI() {
        buildHeader()
        buildScroll()
    }

    private func buildHeader() {
        headerView.backgroundColor = screenBg
        view.addSubview(headerView)
        headerView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 56)
        ])

        let darkGold = UIColor(red: 0.373, green: 0.325, blue: 0.129, alpha: 1) // #5F5321
        setupPillButton(btnBack, title: "Back",
                        icon: UIImage(named: "ic_arrow_left")?.resized(to: CGSize(width: 14, height: 14)),
                        color: darkGold, action: #selector(tappedBack))

        let isDetail = { if case .detail = self.mode { return true }; return false }()
        lblTitle.text = isDetail ? "Event Details" : "Create Event"
        lblTitle.textColor = tealColor
        lblTitle.font = UIFont.boldSystemFont(ofSize: 15)
        lblTitle.textAlignment = .center

        setupPillButton(btnSave, title: "Save Event +",
                        icon: nil, color: darkGold, action: #selector(tappedSave))

        [btnBack, lblTitle, btnSave].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            btnBack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            btnSave.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            btnSave.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            // Title centered on screen, vertically aligned with the button centers
            lblTitle.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            lblTitle.centerYAnchor.constraint(equalTo: btnBack.centerYAnchor),
            lblTitle.leadingAnchor.constraint(greaterThanOrEqualTo: btnBack.trailingAnchor, constant: 8),
            lblTitle.trailingAnchor.constraint(lessThanOrEqualTo: btnSave.leadingAnchor, constant: -8),
        ])
    }

    private func buildScroll() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(scrollContent)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollContent.topAnchor.constraint(equalTo: scrollView.topAnchor),
            scrollContent.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            scrollContent.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            scrollContent.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            scrollContent.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 0
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.addSubview(mainStack)
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: scrollContent.topAnchor, constant: 8),
            mainStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: scrollContent.bottomAnchor, constant: -32)
        ])

        // EVENT DETAILS section
        mainStack.addArrangedSubview(sectionHeader("Create Event"))
        let detailsCard = buildDetailsCard()
        mainStack.addArrangedSubview(detailsCard)
        mainStack.setCustomSpacing(16, after: detailsCard)

        // Vote Schedule is now inside detailsCard (between Description and Due Date)

        // VOTE QUESTIONS section (Vote type only)
        mainStack.addArrangedSubview(sectionHeader("Vote Questions"))
        let vqCard = buildVoteQuestionsSection()
        mainStack.addArrangedSubview(vqCard)
        mainStack.setCustomSpacing(16, after: vqCard)

        // ATTACHMENT section — hidden for Vote events (Android: show(panelAttachment, !vote))
        let attachHeader = sectionHeader("Attachment")
        attachmentSectionHeader = attachHeader
        mainStack.addArrangedSubview(attachHeader)
        let attachCard = buildAttachmentCard()
        attachmentSectionCard = attachCard
        mainStack.addArrangedSubview(attachCard)
        mainStack.setCustomSpacing(16, after: attachCard)

        // ASSIGN USER section
        mainStack.addArrangedSubview(sectionHeader("Assign user"))
        let usersCard = buildUsersCard()
        mainStack.addArrangedSubview(usersCard)
        mainStack.setCustomSpacing(24, after: usersCard)

        // Initial visibility based on event type
        updateTypeVisibility()
    }

    // MARK: - Scope View
    private var scopeContainerView: UIView?

    private func buildScopeView() -> UIView? {
        guard case .create(let targetType, _, let pathName, let trackName, let destinationName) = mode else {
            // In detail mode: always show "EVENT FOR" row (Android always shows it).
            // Chips are added later by populateScopeView once detail loads.
            let container = makeScopeRow(pathName: nil, trackName: nil, destinationName: nil, targetType: nil)
            scopeContainerView = container
            return container
        }
        guard let pathName = pathName, !pathName.isEmpty else { return nil }

        return makeScopeRow(pathName: pathName as String?, trackName: trackName, destinationName: destinationName, targetType: targetType)
    }

    private func makeScopeRow(pathName: String?, trackName: String?, destinationName: String?, targetType: String?) -> UIView {
        // Android bg_step_for_card: #FAFBFC fill, 8dp corners, #E3E6E8 1dp border
        // paddingHorizontal=12dp, paddingVertical=10dp
        let card = UIView()
        card.backgroundColor = UIColor(red: 0.980, green: 0.984, blue: 0.988, alpha: 1) // #FAFBFC
        card.layer.cornerRadius = 8
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(red: 0.890, green: 0.902, blue: 0.910, alpha: 1).cgColor // #E3E6E8
        card.layer.masksToBounds = true

        let inner = UIStackView()
        inner.axis = .horizontal
        inner.spacing = 8
        inner.alignment = .center
        inner.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(inner)
        NSLayoutConstraint.activate([
            inner.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            inner.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
            inner.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            inner.trailingAnchor.constraint(lessThanOrEqualTo: card.trailingAnchor, constant: -12),
        ])

        let forLabel = UILabel()
        forLabel.text = "EVENT FOR"
        forLabel.font = UIFont.boldSystemFont(ofSize: 11)
        forLabel.textColor = UIColor(red: 0.537, green: 0.537, blue: 0.537, alpha: 1) // #898989 colorGrayMedium
        forLabel.setContentHuggingPriority(.required, for: .horizontal)
        inner.addArrangedSubview(forLabel)

        let chipsStack = UIStackView()
        chipsStack.axis = .horizontal
        chipsStack.spacing = 4
        chipsStack.alignment = .center
        chipsStack.tag = 99   // used by populateScopeView to find and repopulate chips
        inner.addArrangedSubview(chipsStack)

        func scopeChip(_ text: String, color: UIColor) -> UILabel {
            let lbl = UILabel()
            lbl.text = "  \(text)  "
            lbl.font = UIFont.systemFont(ofSize: 12)
            lbl.textColor = .white
            lbl.backgroundColor = color
            lbl.layer.cornerRadius = 6
            lbl.layer.masksToBounds = true
            return lbl
        }

        func arrow() -> UILabel {
            let lbl = UILabel()
            lbl.text = "›"
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = grayText
            return lbl
        }

        if let pathName = pathName, !pathName.isEmpty {
            chipsStack.addArrangedSubview(scopeChip(pathName, color: tealColor))
        }
        if let track = trackName, !track.isEmpty, targetType != "path" {
            chipsStack.addArrangedSubview(arrow())
            chipsStack.addArrangedSubview(scopeChip(track, color: UIColor(red: 0.42, green: 0.60, blue: 0.47, alpha: 1)))
        }
        if let dest = destinationName, !dest.isEmpty, targetType == "destination" {
            chipsStack.addArrangedSubview(arrow())
            chipsStack.addArrangedSubview(scopeChip(dest, color: UIColor(red: 0.75, green: 0.47, blue: 0.26, alpha: 1)))
        }

        return card
    }

    // MARK: - Vote Schedule Card

    private func buildVoteScheduleCard() {
        voteScheduleCard.backgroundColor = cardBg
        voteScheduleCard.layer.cornerRadius = 8
        voteScheduleCard.layer.borderWidth = 1
        voteScheduleCard.layer.borderColor = UIColor(red: 0.878, green: 0.878, blue: 0.878, alpha: 1).cgColor

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        voteScheduleCard.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: voteScheduleCard.topAnchor),
            stack.bottomAnchor.constraint(equalTo: voteScheduleCard.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: voteScheduleCard.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: voteScheduleCard.trailingAnchor, constant: -14)
        ])

        // "Voting Date & Time" header — matches Android card title
        let titleLbl = UILabel()
        titleLbl.text = "Voting Date & Time"
        titleLbl.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        titleLbl.textColor = darkText
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        let titleWrapper = UIView()
        titleWrapper.heightAnchor.constraint(equalToConstant: 48).isActive = true
        titleWrapper.addSubview(titleLbl)
        NSLayoutConstraint.activate([
            titleLbl.leadingAnchor.constraint(equalTo: titleWrapper.leadingAnchor),
            titleLbl.centerYAnchor.constraint(equalTo: titleWrapper.centerYAnchor)
        ])
        stack.addArrangedSubview(titleWrapper)
        stack.addArrangedSubview(divider())

        let startRow = buildVoteDateTimeRow(label: "Start Voting:", dateBtn: btnVoteStartDate, timeBtn: btnVoteStartTime)
        btnVoteStartDate.setTitle("Select", for: .normal)
        btnVoteStartDate.addTarget(self, action: #selector(tappedVoteStartDate), for: .touchUpInside)
        btnVoteStartTime.setTitle("", for: .normal)
        btnVoteStartTime.addTarget(self, action: #selector(tappedVoteStartTime), for: .touchUpInside)
        stack.addArrangedSubview(startRow)
        stack.addArrangedSubview(divider())

        let endRow = buildVoteDateTimeRow(label: "End Voting:", dateBtn: btnVoteEndDate, timeBtn: btnVoteEndTime)
        btnVoteEndDate.setTitle("Select", for: .normal)
        btnVoteEndDate.addTarget(self, action: #selector(tappedVoteEndDate), for: .touchUpInside)
        btnVoteEndTime.setTitle("", for: .normal)
        btnVoteEndTime.addTarget(self, action: #selector(tappedVoteEndTime), for: .touchUpInside)
        stack.addArrangedSubview(endRow)
    }

    // Dedicated row builder for Vote Schedule — wider label to fit "Start Voting:" / "End Voting:"
    private func buildVoteDateTimeRow(label: String, dateBtn: UIButton, timeBtn: UIButton) -> UIView {
        let row = UIView()
        row.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = grayText
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.setContentHuggingPriority(.required, for: .horizontal)
        lbl.setContentCompressionResistancePriority(.required, for: .horizontal)

        stylePickerButton(dateBtn)
        stylePickerButton(timeBtn)
        dateBtn.contentHorizontalAlignment = .left
        dateBtn.setContentHuggingPriority(.defaultLow, for: .horizontal)
        dateBtn.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        timeBtn.contentHorizontalAlignment = .right
        timeBtn.setContentHuggingPriority(.required, for: .horizontal)
        timeBtn.setContentCompressionResistancePriority(.required, for: .horizontal)

        let contentStack = UIStackView(arrangedSubviews: [dateBtn, timeBtn])
        contentStack.axis = .horizontal
        contentStack.spacing = 8
        contentStack.alignment = .center
        contentStack.distribution = .fill
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        row.addSubview(lbl)
        row.addSubview(contentStack)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            contentStack.leadingAnchor.constraint(equalTo: lbl.trailingAnchor, constant: 8),
            contentStack.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            contentStack.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    // MARK: - Add Question Pill

    private func buildAddQuestionPill() -> UIView {
        let btn = UIButton(type: .system)
        btn.setTitle("+ Add Question", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 14)
        btn.backgroundColor = tealColor
        btn.layer.cornerRadius = 20
        btn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 24, bottom: 10, right: 24)
        btn.addTarget(self, action: #selector(tappedAddQuestion), for: .touchUpInside)

        let wrapper = UIView()
        wrapper.backgroundColor = .clear
        btn.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(btn)
        NSLayoutConstraint.activate([
            btn.centerXAnchor.constraint(equalTo: wrapper.centerXAnchor),
            btn.topAnchor.constraint(equalTo: wrapper.topAnchor),
            btn.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
            btn.heightAnchor.constraint(equalToConstant: 40)
        ])
        return wrapper
    }

    // MARK: - Section Header
    private func sectionHeader(_ title: String) -> UIView {
        let container = UIView()
        container.backgroundColor = tealColor
        container.layer.cornerRadius = 8
        container.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]

        let lbl = UILabel()
        lbl.text = title
        lbl.textColor = .white
        lbl.font = UIFont.boldSystemFont(ofSize: 15)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(lbl)
        NSLayoutConstraint.activate([
            lbl.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            lbl.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -14),
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            lbl.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16)
        ])
        return container
    }

    // MARK: - Details Card
    private func buildDetailsCard() -> UIView {
        let card = UIView()
        card.backgroundColor = cardBg
        card.layer.cornerRadius = 8
        card.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16)
        ])

        // EVENT FOR scope row (always added; hidden if no scope)
        let scopeRow = buildScopeView()
        if let sv = scopeRow {
            stack.addArrangedSubview(sv)
        }

        stack.addArrangedSubview(fieldLabel("Event Type"))
        stack.addArrangedSubview(buildEventTypeSelector())

        stack.addArrangedSubview(fieldLabel("Name"))
        stack.addArrangedSubview(buildNameRow())

        stack.addArrangedSubview(meetingFieldsCard)
        buildMeetingFields()

        stack.addArrangedSubview(voteDescCard)
        buildVoteDesc()
        voteDescCard.isHidden = true

        // Vote Schedule — shown only for Vote type, appears right after Description
        let vsLabel = fieldLabel("Vote Schedule")
        voteScheduleSectionHeader = vsLabel
        vsLabel.isHidden = true
        stack.addArrangedSubview(vsLabel)
        buildVoteScheduleCard()
        voteScheduleCard.isHidden = true
        stack.addArrangedSubview(voteScheduleCard)

        let ddLabel = fieldLabel("Due Date")
        dueDateLabel = ddLabel
        stack.addArrangedSubview(ddLabel)
        let ddCard = buildDueDateCard()
        dueDateCardView = ddCard
        stack.addArrangedSubview(ddCard)

        stack.addArrangedSubview(buildAlertsRow())

        stack.addArrangedSubview(buildExternalUsersLabel())
        stack.addArrangedSubview(buildExternalUsersSection())

        return card
    }

    private func buildEventTypeSelector() -> UIView {
        eventTypeStack.axis = .horizontal
        eventTypeStack.spacing = 16
        eventTypeStack.alignment = .center
        eventTypeStack.distribution = .fillEqually

        let types = ["Meeting", "Reminder", "Vote"]
        eventTypeButtons = []
        for typeName in types {
            let btn = UIButton(type: .custom)
            let isSelected = typeName == eventType

            // Radio circle indicator
            let radioSize: CGFloat = 18
            btn.translatesAutoresizingMaskIntoConstraints = false

            // Build composite view: radio + label
            let container = UIStackView()
            container.axis = .horizontal
            container.spacing = 6
            container.alignment = .center
            container.isUserInteractionEnabled = false

            let radioOuter = UIView()
            radioOuter.layer.cornerRadius = radioSize / 2
            radioOuter.layer.borderWidth = 2
            radioOuter.layer.borderColor = isSelected ? tealColor.cgColor : UIColor(white: 0.65, alpha: 1).cgColor
            radioOuter.backgroundColor = .clear
            radioOuter.translatesAutoresizingMaskIntoConstraints = false
            radioOuter.widthAnchor.constraint(equalToConstant: radioSize).isActive = true
            radioOuter.heightAnchor.constraint(equalToConstant: radioSize).isActive = true

            let radioInner = UIView()
            radioInner.layer.cornerRadius = (radioSize - 8) / 2
            radioInner.backgroundColor = isSelected ? tealColor : .clear
            radioInner.translatesAutoresizingMaskIntoConstraints = false
            radioOuter.addSubview(radioInner)
            NSLayoutConstraint.activate([
                radioInner.centerXAnchor.constraint(equalTo: radioOuter.centerXAnchor),
                radioInner.centerYAnchor.constraint(equalTo: radioOuter.centerYAnchor),
                radioInner.widthAnchor.constraint(equalToConstant: radioSize - 8),
                radioInner.heightAnchor.constraint(equalToConstant: radioSize - 8)
            ])
            radioOuter.tag = 100 // marker for radio inner

            let lbl = UILabel()
            lbl.text = typeName
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = darkText

            container.addArrangedSubview(radioOuter)
            container.addArrangedSubview(lbl)
            container.translatesAutoresizingMaskIntoConstraints = false

            let wrapper = UIView()
            wrapper.addSubview(container)
            NSLayoutConstraint.activate([
                container.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                container.centerYAnchor.constraint(equalTo: wrapper.centerYAnchor),
                wrapper.heightAnchor.constraint(equalToConstant: 36)
            ])

            let tapBtn = UIButton(type: .system)
            tapBtn.translatesAutoresizingMaskIntoConstraints = false
            wrapper.addSubview(tapBtn)
            NSLayoutConstraint.activate([
                tapBtn.topAnchor.constraint(equalTo: wrapper.topAnchor),
                tapBtn.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
                tapBtn.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                tapBtn.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor)
            ])
            tapBtn.accessibilityLabel = typeName
            tapBtn.addTarget(self, action: #selector(eventTypeRadioTapped(_:)), for: .touchUpInside)

            // Store radio views for updating
            radioOuter.accessibilityIdentifier = typeName
            eventTypeButtons.append(tapBtn)
            eventTypeStack.addArrangedSubview(wrapper)
        }
        return eventTypeStack
    }

    private func updateEventTypeRadio() {
        let types = ["Meeting", "Reminder", "Vote"]
        for (i, wrapper) in eventTypeStack.arrangedSubviews.enumerated() {
            guard i < types.count else { continue }
            let typeName = types[i]
            let isSelected = typeName == eventType
            // Find radioOuter in wrapper's subview hierarchy
            if let container = wrapper.subviews.compactMap({ $0 as? UIStackView }).first {
                for sub in container.arrangedSubviews {
                    if sub.tag == 100 { // radioOuter
                        sub.layer.borderColor = isSelected ? tealColor.cgColor : UIColor(white: 0.65, alpha: 1).cgColor
                        if let inner = sub.subviews.first {
                            inner.backgroundColor = isSelected ? tealColor : .clear
                        }
                    }
                    if let lbl = sub as? UILabel {
                        lbl.textColor = darkText
                    }
                }
            }
        }
    }

    private func buildNameRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 6
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor // #DBDBDB - matches Android bg_edittext stroke

        txtEventName.placeholder = "Add event name"
        txtEventName.font = UIFont.systemFont(ofSize: 14)
        txtEventName.textColor = darkText
        txtEventName.backgroundColor = .clear
        txtEventName.translatesAutoresizingMaskIntoConstraints = false

        viewColorDot.layer.cornerRadius = 10 // full circle (20/2)
        viewColorDot.backgroundColor = hexColor(selectedColorHex)
        viewColorDot.translatesAutoresizingMaskIntoConstraints = false
        viewColorDot.widthAnchor.constraint(equalToConstant: 20).isActive = true
        viewColorDot.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let chevronImg = UIImage(named: "ic_down_arrow") ?? UIImage(systemName: "chevron.down")
        let chevron = UIImageView(image: chevronImg)
        chevron.tintColor = UIColor(red: 0.537, green: 0.537, blue: 0.537, alpha: 1) // #898989
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.widthAnchor.constraint(equalToConstant: 12).isActive = true
        chevron.heightAnchor.constraint(equalToConstant: 12).isActive = true

        let colorStack = UIStackView(arrangedSubviews: [viewColorDot, chevron])
        colorStack.axis = .horizontal
        colorStack.spacing = 4
        colorStack.alignment = .center
        colorStack.backgroundColor = UIColor(red: 0.933, green: 0.941, blue: 0.949, alpha: 1) // #EEF0F2
        colorStack.layer.cornerRadius = 8
        colorStack.isLayoutMarginsRelativeArrangement = true
        colorStack.layoutMargins = UIEdgeInsets(top: 5, left: 5, bottom: 5, right: 5)
        colorStack.translatesAutoresizingMaskIntoConstraints = false

        let tapColor = UITapGestureRecognizer(target: self, action: #selector(tappedColorPicker))
        colorStack.addGestureRecognizer(tapColor)
        colorStack.isUserInteractionEnabled = true

        container.addSubview(txtEventName)
        container.addSubview(colorStack)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            txtEventName.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            txtEventName.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            txtEventName.trailingAnchor.constraint(equalTo: colorStack.leadingAnchor, constant: -8),
            colorStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            colorStack.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        return container
    }

    private func buildMeetingFields() {
        meetingFieldsCard.backgroundColor = .clear
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        meetingFieldsCard.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: meetingFieldsCard.topAnchor),
            stack.bottomAnchor.constraint(equalTo: meetingFieldsCard.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: meetingFieldsCard.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: meetingFieldsCard.trailingAnchor)
        ])
        stack.addArrangedSubview(fieldLabel("Meeting link"))
        stack.addArrangedSubview(buildMeetingLinkRow())
        stack.addArrangedSubview(fieldLabel("Location"))
        stack.addArrangedSubview(fieldInput(textField: txtLocation, placeholder: "Add location", icon: "ic_location_pin"))
    }

    private func buildMeetingLinkRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 6
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor // #DBDBDB - matches Android bg_edittext stroke

        txtMeetingLink.placeholder = "Add meeting link"
        txtMeetingLink.font = UIFont.systemFont(ofSize: 14)
        txtMeetingLink.textColor = darkText
        txtMeetingLink.backgroundColor = .clear
        txtMeetingLink.keyboardType = .URL
        txtMeetingLink.autocapitalizationType = .none
        txtMeetingLink.translatesAutoresizingMaskIntoConstraints = false

        // Provider badge (32×32 colored bg + white icon inside) — matches Android ~32dp badge
        provIconBadge.translatesAutoresizingMaskIntoConstraints = false
        provIconBadge.widthAnchor.constraint(equalToConstant: 22).isActive = true
        provIconBadge.heightAnchor.constraint(equalToConstant: 22).isActive = true
        
        provIconImage.tintColor = .white
        provIconImage.contentMode = .scaleAspectFit
        provIconImage.translatesAutoresizingMaskIntoConstraints = false
        provIconBadge.addSubview(provIconImage)
        NSLayoutConstraint.activate([
            provIconImage.centerXAnchor.constraint(equalTo: provIconBadge.centerXAnchor),
            provIconImage.centerYAnchor.constraint(equalTo: provIconBadge.centerYAnchor),
            provIconImage.widthAnchor.constraint(equalToConstant: 14),
            provIconImage.heightAnchor.constraint(equalToConstant: 14)
        ])

        // Dropdown arrow — ic_down_arrow, gray tint
        let provChevronImg = UIImage(named: "ic_down_arrow") ?? UIImage(systemName: "chevron.down")
        let provChevron = UIImageView(image: provChevronImg)
        provChevron.tintColor = UIColor(red: 0.537, green: 0.537, blue: 0.537, alpha: 1) // #898989
        provChevron.contentMode = .scaleAspectFit
        provChevron.translatesAutoresizingMaskIntoConstraints = false
        provChevron.widthAnchor.constraint(equalToConstant: 12).isActive = true
        provChevron.heightAnchor.constraint(equalToConstant: 12).isActive = true

        // Chip container: #EEF0F2 bg, 8pt corners, 5pt padding (matches color picker chip)
        let provChip = UIStackView(arrangedSubviews: [provIconBadge, provChevron])
        provChip.axis = .horizontal
        provChip.spacing = 6
        provChip.alignment = .center
        provChip.backgroundColor = UIColor(red: 0.933, green: 0.941, blue: 0.949, alpha: 1) // #EEF0F2
        provChip.layer.cornerRadius = 8
        provChip.isLayoutMarginsRelativeArrangement = true
        provChip.layoutMargins = UIEdgeInsets(top: 5, left: 5, bottom: 5, right: 8)
        provChip.translatesAutoresizingMaskIntoConstraints = false
        let provTap = UITapGestureRecognizer(target: self, action: #selector(tappedProvider))
        provChip.addGestureRecognizer(provTap)
        provChip.isUserInteractionEnabled = true

        btnProvider.setTitle("", for: .normal)
        btnProvider.translatesAutoresizingMaskIntoConstraints = false
        btnProvider.addTarget(self, action: #selector(tappedProvider), for: .touchUpInside)

        // Apply default provider icon/color
        applyMeetingProviderIcon(meetingProvider)

        container.addSubview(txtMeetingLink)
        container.addSubview(provChip)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            txtMeetingLink.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            txtMeetingLink.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            txtMeetingLink.trailingAnchor.constraint(equalTo: provChip.leadingAnchor, constant: -8),
            provChip.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            provChip.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        return container
    }

    private func buildVoteDesc() {
        voteDescCard.backgroundColor = .clear
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        voteDescCard.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: voteDescCard.topAnchor),
            stack.bottomAnchor.constraint(equalTo: voteDescCard.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: voteDescCard.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: voteDescCard.trailingAnchor)
        ])
        stack.addArrangedSubview(fieldLabel("Description"))
        let descBg = UIView()
        descBg.backgroundColor = fieldBg
        descBg.layer.cornerRadius = 8
        descBg.layer.borderWidth = 1
        descBg.layer.borderColor = UIColor(red: 0.878, green: 0.878, blue: 0.878, alpha: 1).cgColor
        tvDescription.font = UIFont.systemFont(ofSize: 14)
        tvDescription.textColor = darkText
        tvDescription.backgroundColor = .clear
        tvDescription.isScrollEnabled = false
        tvDescription.translatesAutoresizingMaskIntoConstraints = false
        descBg.addSubview(tvDescription)
        NSLayoutConstraint.activate([
            tvDescription.topAnchor.constraint(equalTo: descBg.topAnchor, constant: 10),
            tvDescription.bottomAnchor.constraint(equalTo: descBg.bottomAnchor, constant: -10),
            tvDescription.leadingAnchor.constraint(equalTo: descBg.leadingAnchor, constant: 12),
            tvDescription.trailingAnchor.constraint(equalTo: descBg.trailingAnchor, constant: -12),
            descBg.heightAnchor.constraint(greaterThanOrEqualToConstant: 96)
        ])
        stack.addArrangedSubview(descBg)
    }

    private func buildDueDateCard() -> UIView {
        let card = UIView()
        card.backgroundColor = fieldBg
        card.layer.cornerRadius = 6
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor // #DBDBDB - matches Android bg_edittext stroke

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14)
        ])

        let allDayRow = UIView()
        allDayRow.heightAnchor.constraint(equalToConstant: 48).isActive = true
        let allDayLabel = UILabel()
        allDayLabel.text = "All Day:"
        allDayLabel.font = UIFont.systemFont(ofSize: 13)
        allDayLabel.textColor = grayText
        allDayLabel.translatesAutoresizingMaskIntoConstraints = false
        switchAllDay.translatesAutoresizingMaskIntoConstraints = false
        switchAllDay.onTintColor = goldColor
        switchAllDay.tintColor = UIColor(red: 0.871, green: 0.867, blue: 0.867, alpha: 1) // #DEDDDD off-track
        switchAllDay.layer.cornerRadius = 16
        switchAllDay.transform = CGAffineTransform(scaleX: 0.7, y: 0.7) // scale 51×31 → ~36×22, matches Android 36×20dp
        switchAllDay.addTarget(self, action: #selector(allDayToggled), for: .valueChanged)
        allDayRow.addSubview(allDayLabel)
        allDayRow.addSubview(switchAllDay)
        NSLayoutConstraint.activate([
            allDayLabel.leadingAnchor.constraint(equalTo: allDayRow.leadingAnchor),
            allDayLabel.centerYAnchor.constraint(equalTo: allDayRow.centerYAnchor),
            switchAllDay.trailingAnchor.constraint(equalTo: allDayRow.trailingAnchor),
            switchAllDay.centerYAnchor.constraint(equalTo: allDayRow.centerYAnchor)
        ])
        stack.addArrangedSubview(allDayRow)
        stack.addArrangedSubview(divider())

        let startsRow = buildDateTimeRow(label: "Starts:", dateBtn: btnStartDate, timeBtn: btnStartTime)
        btnStartDate.setTitle("Select", for: .normal)
        btnStartDate.addTarget(self, action: #selector(tappedStartDate), for: .touchUpInside)
        btnStartTime.setTitle("", for: .normal)
        btnStartTime.addTarget(self, action: #selector(tappedStartTime), for: .touchUpInside)
        stack.addArrangedSubview(startsRow)
        stack.addArrangedSubview(divider())

        let endsRow = buildDateTimeRow(label: "Ends:", dateBtn: btnEndDate, timeBtn: btnEndTime)
        btnEndDate.setTitle("Select", for: .normal)
        btnEndDate.addTarget(self, action: #selector(tappedEndDate), for: .touchUpInside)
        btnEndTime.setTitle("", for: .normal)
        btnEndTime.addTarget(self, action: #selector(tappedEndTime), for: .touchUpInside)
        stack.addArrangedSubview(endsRow)
        stack.addArrangedSubview(divider())

        let repeatRow = buildPickerRow(label: "Repeat", btn: btnRepeat, defaultText: "Never")
        btnRepeat.addTarget(self, action: #selector(tappedRepeat), for: .touchUpInside)
        repeatAnchorView = repeatRow
        stack.addArrangedSubview(repeatRow)

        return card
    }

    private func buildDateTimeRow(label: String, dateBtn: UIButton, timeBtn: UIButton) -> UIView {
        let row = UIView()
        row.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = grayText
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.setContentHuggingPriority(.required, for: .horizontal)

        stylePickerButton(dateBtn)
        stylePickerButton(timeBtn)
        // date fills remaining space (like Android weight=1); time wraps content at trailing
        dateBtn.contentHorizontalAlignment = .left
        dateBtn.setContentHuggingPriority(.defaultLow, for: .horizontal)
        dateBtn.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        timeBtn.contentHorizontalAlignment = .right
        timeBtn.setContentHuggingPriority(.required, for: .horizontal)
        timeBtn.setContentCompressionResistancePriority(.required, for: .horizontal)

        let contentStack = UIStackView(arrangedSubviews: [dateBtn, timeBtn])
        contentStack.axis = .horizontal
        contentStack.spacing = 8
        contentStack.alignment = .center
        contentStack.distribution = .fill
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        row.addSubview(lbl)
        row.addSubview(contentStack)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.widthAnchor.constraint(equalToConstant: 64),
            contentStack.leadingAnchor.constraint(equalTo: lbl.trailingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            contentStack.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func buildPickerRow(label: String, btn: UIButton, defaultText: String) -> UIView {
        let row = UIView()
        row.heightAnchor.constraint(equalToConstant: 48).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = grayText
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.setContentHuggingPriority(.required, for: .horizontal)

        stylePickerButton(btn)
        btn.setTitle(defaultText, for: .normal)
        btn.contentHorizontalAlignment = .left
        btn.translatesAutoresizingMaskIntoConstraints = false

        let chevron = UIImageView(image: UIImage(named: "ic_down_arrow")?.withRenderingMode(.alwaysTemplate))
        chevron.tintColor = grayText
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.widthAnchor.constraint(equalToConstant: 14).isActive = true
        chevron.heightAnchor.constraint(equalToConstant: 14).isActive = true

        row.addSubview(lbl)
        row.addSubview(btn)
        row.addSubview(chevron)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.widthAnchor.constraint(equalToConstant: 64),
            btn.leadingAnchor.constraint(equalTo: lbl.trailingAnchor),
            btn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            btn.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -8),
            chevron.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            chevron.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func buildAlertsRow() -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 12
        row.distribution = .fillEqually

        func alertColumn(label: String, btn: UIButton, defaultText: String) -> UIView {
            let col = UIStackView()
            col.axis = .vertical
            col.spacing = 6
            col.addArrangedSubview(fieldLabel(label))
            stylePickerButton(btn)
            btn.setTitle(defaultText, for: .normal)
            btn.contentHorizontalAlignment = .left
            btn.setContentHuggingPriority(.defaultLow, for: .horizontal)
            let container = UIView()
            container.backgroundColor = fieldBg
            container.layer.cornerRadius = 6
            container.layer.borderWidth = 1
            container.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor
            btn.translatesAutoresizingMaskIntoConstraints = false
            let chevron = UIImageView(image: UIImage(named: "ic_down_arrow")?.withRenderingMode(.alwaysTemplate))
            chevron.tintColor = grayText
            chevron.contentMode = .scaleAspectFit
            chevron.translatesAutoresizingMaskIntoConstraints = false
            chevron.widthAnchor.constraint(equalToConstant: 14).isActive = true
            chevron.heightAnchor.constraint(equalToConstant: 14).isActive = true
            chevron.setContentHuggingPriority(.required, for: .horizontal)
            container.addSubview(btn)
            container.addSubview(chevron)
            NSLayoutConstraint.activate([
                container.heightAnchor.constraint(equalToConstant: 44),
                btn.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                btn.topAnchor.constraint(equalTo: container.topAnchor),
                btn.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                btn.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -4),
                chevron.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
                chevron.centerYAnchor.constraint(equalTo: container.centerYAnchor)
            ])
            col.addArrangedSubview(container)
            return col
        }

        btnAlert.addTarget(self, action: #selector(tappedAlert), for: .touchUpInside)
        btnSecondAlert.addTarget(self, action: #selector(tappedSecondAlert), for: .touchUpInside)

        row.addArrangedSubview(alertColumn(label: "Alert", btn: btnAlert, defaultText: "None"))
        row.addArrangedSubview(alertColumn(label: "Second Alert", btn: btnSecondAlert, defaultText: "None"))
        return row
    }

    private func buildExternalUsersLabel() -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center

        let mailIcon = UIImageView(image: UIImage(systemName: "envelope"))
        mailIcon.tintColor = tealColor
        mailIcon.contentMode = .scaleAspectFit
        mailIcon.translatesAutoresizingMaskIntoConstraints = false
        mailIcon.widthAnchor.constraint(equalToConstant: 15).isActive = true
        mailIcon.heightAnchor.constraint(equalToConstant: 15).isActive = true

        let lbl = fieldLabel("External Users")
        stack.addArrangedSubview(mailIcon)
        stack.addArrangedSubview(lbl)
        return stack
    }

    private func buildExternalUsersSection() -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8

        let inputRow = UIView()
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 6
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor // #DBDBDB - matches Android bg_edittext stroke
        txtExternalEmail.placeholder = "Enter email address"
        txtExternalEmail.font = UIFont.systemFont(ofSize: 14)
        txtExternalEmail.textColor = darkText
        txtExternalEmail.backgroundColor = .clear
        txtExternalEmail.keyboardType = .emailAddress
        txtExternalEmail.autocapitalizationType = .none
        txtExternalEmail.delegate = self
        txtExternalEmail.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(txtExternalEmail)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(equalToConstant: 44),
            txtExternalEmail.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            txtExternalEmail.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            txtExternalEmail.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])

        let addBtn = UIButton(type: .system)
        addBtn.setTitle("+ Add", for: .normal)
        addBtn.setTitleColor(UIColor(red: 0.37, green: 0.33, blue: 0.13, alpha: 1.0), for: .normal)
        addBtn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        addBtn.backgroundColor = goldColor
        addBtn.layer.cornerRadius = 8
        addBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        addBtn.addTarget(self, action: #selector(tappedAddEmail), for: .touchUpInside)
        addBtn.translatesAutoresizingMaskIntoConstraints = false

        inputRow.addSubview(container)
        inputRow.addSubview(addBtn)
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            container.leadingAnchor.constraint(equalTo: inputRow.leadingAnchor),
            container.centerYAnchor.constraint(equalTo: inputRow.centerYAnchor),
            container.trailingAnchor.constraint(equalTo: addBtn.leadingAnchor, constant: -8),
            addBtn.trailingAnchor.constraint(equalTo: inputRow.trailingAnchor),
            addBtn.centerYAnchor.constraint(equalTo: inputRow.centerYAnchor),
            inputRow.heightAnchor.constraint(equalToConstant: 44)
        ])
        stack.addArrangedSubview(inputRow)

        emailChipsStack.axis = .vertical
        emailChipsStack.spacing = 6
        emailChipsStack.alignment = .fill
        stack.addArrangedSubview(emailChipsStack)

        return stack
    }

    // MARK: - Vote Questions Section

    private func buildVoteQuestionsSection() -> UIView {
        voteQuestionsCard.backgroundColor = cardBg
        voteQuestionsCard.layer.cornerRadius = 8
        voteQuestionsCard.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        // Outer stack: question cards + Add Question button at bottom
        let outerStack = UIStackView()
        outerStack.axis = .vertical
        outerStack.spacing = 16
        outerStack.translatesAutoresizingMaskIntoConstraints = false
        voteQuestionsCard.addSubview(outerStack)
        NSLayoutConstraint.activate([
            outerStack.topAnchor.constraint(equalTo: voteQuestionsCard.topAnchor, constant: 16),
            outerStack.bottomAnchor.constraint(equalTo: voteQuestionsCard.bottomAnchor, constant: -16),
            outerStack.leadingAnchor.constraint(equalTo: voteQuestionsCard.leadingAnchor, constant: 16),
            outerStack.trailingAnchor.constraint(equalTo: voteQuestionsCard.trailingAnchor, constant: -16)
        ])

        voteQuestionsStack.axis = .vertical
        voteQuestionsStack.spacing = 16
        outerStack.addArrangedSubview(voteQuestionsStack)

        // Add Question button — inside the card at the bottom (matches Android)
        let pill = buildAddQuestionPill()
        addQuestionPillView = pill
        outerStack.addArrangedSubview(pill)

        return voteQuestionsCard
    }

    private func rebuildVoteQuestionsUI() {
        voteQuestionsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (qIndex, _) in voteQuestions.enumerated() {
            voteQuestionsStack.addArrangedSubview(buildQuestionView(at: qIndex))
        }
    }

    private func buildQuestionView(at qIndex: Int) -> UIView {
        let card = UIView()
        card.backgroundColor = UIColor(red: 0.969, green: 0.969, blue: 0.969, alpha: 1) // Android: light gray bg
        card.layer.cornerRadius = 8
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(white: 0.85, alpha: 1).cgColor

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12)
        ])

        // Header: "QUESTION N" label + X button
        // Android: hides X on first question when it's the only one
        let headerRow = UIStackView()
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center
        let qLabel = UILabel()
        qLabel.text = voteQuestions.count == 1 ? "QUESTION" : "QUESTION \(qIndex + 1)"
        qLabel.font = UIFont.boldSystemFont(ofSize: 11)
        qLabel.textColor = grayText
        let deleteQBtn = UIButton(type: .system)
        deleteQBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        deleteQBtn.tintColor = grayText
        deleteQBtn.tag = qIndex
        deleteQBtn.addTarget(self, action: #selector(tappedDeleteQuestion(_:)), for: .touchUpInside)
        // Android: hide X when this is the only question (index 0 and count == 1)
        deleteQBtn.isHidden = (qIndex == 0 && voteQuestions.count == 1)
        headerRow.addArrangedSubview(qLabel)
        headerRow.addArrangedSubview(UIView())
        headerRow.addArrangedSubview(deleteQBtn)
        stack.addArrangedSubview(headerRow)

        // Question text field — bordered box (Android: EditText with bg_edittext stroke)
        let qField = UITextField()
        qField.text = voteQuestions[qIndex].question
        qField.placeholder = "Enter question"
        qField.font = UIFont.systemFont(ofSize: 14)
        qField.textColor = darkText
        qField.backgroundColor = .white
        qField.layer.cornerRadius = 6
        qField.layer.borderWidth = 1
        qField.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor
        qField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        qField.leftViewMode = .always
        qField.heightAnchor.constraint(equalToConstant: 44).isActive = true
        qField.tag = qIndex * 1000
        qField.addTarget(self, action: #selector(questionTextChanged(_:)), for: .editingChanged)
        stack.addArrangedSubview(qField)

        // "OPTIONS" subheader (Android: uppercase gray label)
        let optionsLabel = UILabel()
        optionsLabel.text = "OPTIONS"
        optionsLabel.font = UIFont.boldSystemFont(ofSize: 11)
        optionsLabel.textColor = grayText
        stack.addArrangedSubview(optionsLabel)

        // Options card: all options grouped in one bordered card
        let optCard = UIView()
        optCard.backgroundColor = .white
        optCard.layer.cornerRadius = 6
        optCard.layer.borderWidth = 1
        optCard.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor

        let optStack = UIStackView()
        optStack.axis = .vertical
        optStack.spacing = 0
        optStack.translatesAutoresizingMaskIntoConstraints = false
        optCard.addSubview(optStack)
        NSLayoutConstraint.activate([
            optStack.topAnchor.constraint(equalTo: optCard.topAnchor),
            optStack.bottomAnchor.constraint(equalTo: optCard.bottomAnchor),
            optStack.leadingAnchor.constraint(equalTo: optCard.leadingAnchor),
            optStack.trailingAnchor.constraint(equalTo: optCard.trailingAnchor)
        ])

        let optionCount = voteQuestions[qIndex].options.count
        for (oIndex, option) in voteQuestions[qIndex].options.enumerated() {
            if oIndex > 0 { optStack.addArrangedSubview(divider()) }
            // Android: X only visible when > 2 options
            let showRemove = optionCount > 2
            let optRow = buildOptionRow(qIndex: qIndex, oIndex: oIndex, text: option.label, showRemove: showRemove)
            optStack.addArrangedSubview(optRow)
        }

        // "Add" placeholder row at bottom of options card (Android pattern)
        if optionCount > 0 { optStack.addArrangedSubview(divider()) }
        let addRow = UIView()
        addRow.heightAnchor.constraint(equalToConstant: 40).isActive = true
        let addLbl = UILabel()
        addLbl.text = "Add"
        addLbl.font = UIFont.systemFont(ofSize: 13)
        addLbl.textColor = UIColor(white: 0.65, alpha: 1)
        addLbl.translatesAutoresizingMaskIntoConstraints = false
        let addTap = UIButton(type: .system)
        addTap.tag = qIndex
        addTap.addTarget(self, action: #selector(tappedAddOption(_:)), for: .touchUpInside)
        addTap.translatesAutoresizingMaskIntoConstraints = false
        addRow.addSubview(addLbl)
        addRow.addSubview(addTap)
        NSLayoutConstraint.activate([
            addLbl.leadingAnchor.constraint(equalTo: addRow.leadingAnchor, constant: 12),
            addLbl.centerYAnchor.constraint(equalTo: addRow.centerYAnchor),
            addTap.topAnchor.constraint(equalTo: addRow.topAnchor),
            addTap.bottomAnchor.constraint(equalTo: addRow.bottomAnchor),
            addTap.leadingAnchor.constraint(equalTo: addRow.leadingAnchor),
            addTap.trailingAnchor.constraint(equalTo: addRow.trailingAnchor)
        ])
        optStack.addArrangedSubview(addRow)
        stack.addArrangedSubview(optCard)

        // Allow Multiple toggle
        stack.addArrangedSubview(buildToggleRow(
            title: "Allow multiple answers",
            subtitle: nil,
            isOn: voteQuestions[qIndex].allowMultiple,
            tag: qIndex,
            action: #selector(allowMultipleToggled(_:))
        ))

        // Don't show results toggle
        stack.addArrangedSubview(buildToggleRow(
            title: "Don't show results",
            subtitle: "Emailed to voters when voting closes",
            isOn: voteQuestions[qIndex].dontShowResults,
            tag: qIndex + 500,
            action: #selector(dontShowResultsToggled(_:))
        ))

        // Per-question file attachment (Android: External + Internal per question)
        stack.addArrangedSubview(buildQuestionAttachmentSection(qIndex: qIndex))

        return card
    }

    private func buildToggleRow(title: String, subtitle: String?, isOn: Bool, tag: Int, action: Selector) -> UIView {
        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 6
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor

        let sw = UISwitch()
        sw.isOn = isOn
        sw.onTintColor = goldColor
        sw.tag = tag
        sw.addTarget(self, action: action, for: .valueChanged)
        sw.translatesAutoresizingMaskIntoConstraints = false

        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = UIFont.systemFont(ofSize: 13)
        titleLbl.textColor = darkText
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(titleLbl)
        card.addSubview(sw)

        if let sub = subtitle {
            let subLbl = UILabel()
            subLbl.text = sub
            subLbl.font = UIFont.systemFont(ofSize: 11)
            subLbl.textColor = grayText
            subLbl.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(subLbl)
            NSLayoutConstraint.activate([
                titleLbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                titleLbl.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
                subLbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                subLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 2),
                subLbl.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
                sw.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
                sw.centerYAnchor.constraint(equalTo: card.centerYAnchor)
            ])
        } else {
            card.heightAnchor.constraint(equalToConstant: 44).isActive = true
            NSLayoutConstraint.activate([
                titleLbl.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                titleLbl.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                sw.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
                sw.centerYAnchor.constraint(equalTo: card.centerYAnchor)
            ])
        }
        return card
    }

    private func buildQuestionAttachmentSection(qIndex: Int) -> UIView {
        let outerStack = UIStackView()
        outerStack.axis = .vertical
        outerStack.spacing = 8

        let hStack = UIStackView()
        hStack.axis = .horizontal
        hStack.spacing = 12
        hStack.distribution = .fillEqually

        // External upload zone
        let extStack = UIStackView()
        extStack.axis = .vertical
        extStack.spacing = 4
        extStack.alignment = .fill
        let extLabel = attachmentLabel(icon: "ic_cloud_upload_outline", text: "External", color: tealColor)
        let extZone = uploadZone(icon: "ic_cloud_upload_outline", label: "Select file from local system", action: #selector(tappedQuestionExternalFile(_:)), tint: tealColor)
        extZone.tag = qIndex
        extStack.addArrangedSubview(extLabel)
        extStack.addArrangedSubview(extZone)

        // Internal vault zone
        let intStack = UIStackView()
        intStack.axis = .vertical
        intStack.spacing = 4
        intStack.alignment = .fill
        let intLabel = attachmentLabel(icon: "ic_folder_outline", text: "Internal", color: goldColor)
        let intZone = uploadZone(icon: "ic_folder_outline", label: "Select from Path Vault", action: #selector(tappedQuestionVaultFile(_:)), tint: goldColor, isInternal: true)
        intZone.tag = qIndex
        intStack.addArrangedSubview(intLabel)
        intStack.addArrangedSubview(intZone)

        hStack.addArrangedSubview(extStack)
        hStack.addArrangedSubview(intStack)
        outerStack.addArrangedSubview(hStack)

        // Show locally-picked external files for this question
        let q = voteQuestions[qIndex]
        for (fileTag, file) in q.localExternalFiles {
            outerStack.addArrangedSubview(questionFileRow(
                name: file.fileName,
                onRemove: { [weak self] in
                    guard let self = self else { return }
                    self.voteQuestions[qIndex].localExternalFiles.removeAll { $0.tag == fileTag }
                    self.rebuildVoteQuestionsUI()
                }
            ))
        }

        // Show vault attachments for this question
        for vault in q.vaultAttachments {
            outerStack.addArrangedSubview(questionFileRow(
                name: vault.name,
                onRemove: { [weak self] in
                    guard let self = self else { return }
                    self.voteQuestions[qIndex].vaultAttachments.removeAll { $0.id == vault.id }
                    self.rebuildVoteQuestionsUI()
                }
            ))
        }

        return outerStack
    }

    private func questionFileRow(name: String, onRemove: @escaping () -> Void) -> UIView {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true

        let icon = UIImageView(image: UIImage(named: fileIconName(for: name))?.withRenderingMode(.alwaysTemplate))
        icon.tintColor = grayText
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 20).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let nameLbl = UILabel()
        nameLbl.text = name
        nameLbl.font = UIFont.systemFont(ofSize: 12)
        nameLbl.textColor = darkText
        nameLbl.lineBreakMode = .byTruncatingMiddle
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        let removeBtn = UIButton(type: .custom)
        removeBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        removeBtn.tintColor = UIColor(red: 0.898, green: 0.224, blue: 0.208, alpha: 1)
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 28).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 28).isActive = true

        // Capture the closure in a wrapper action
        let action = ClosureAction(action: onRemove)
        objc_setAssociatedObject(removeBtn, &ClosureAction.key, action, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        removeBtn.addTarget(action, action: #selector(ClosureAction.invoke), for: .touchUpInside)

        row.addSubview(icon)
        row.addSubview(nameLbl)
        row.addSubview(removeBtn)
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            nameLbl.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            nameLbl.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -6),
            nameLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            removeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func buildOptionRow(qIndex: Int, oIndex: Int, text: String, showRemove: Bool = true) -> UIView {
        let row = UIView()
        row.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let optField = UITextField()
        optField.text = text
        optField.placeholder = "Option \(oIndex + 1)"
        optField.font = UIFont.systemFont(ofSize: 13)
        optField.textColor = darkText
        optField.backgroundColor = .clear
        optField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        optField.leftViewMode = .always
        optField.tag = qIndex * 1000 + oIndex + 1
        optField.addTarget(self, action: #selector(optionTextChanged(_:)), for: .editingChanged)
        optField.translatesAutoresizingMaskIntoConstraints = false

        // Drag handle (≡) — Android: imgOptionHandle
        let dragHandle = UIImageView(image: UIImage(systemName: "line.3.horizontal"))
        dragHandle.tintColor = UIColor(white: 0.70, alpha: 1)
        dragHandle.contentMode = .scaleAspectFit
        dragHandle.translatesAutoresizingMaskIntoConstraints = false
        dragHandle.widthAnchor.constraint(equalToConstant: 20).isActive = true
        dragHandle.heightAnchor.constraint(equalToConstant: 20).isActive = true

        // Gray circle X button — Android: btnRemoveOption, only visible when > 2 options
        let removeBtn = UIButton(type: .system)
        removeBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        removeBtn.tintColor = UIColor(white: 0.70, alpha: 1)
        removeBtn.tag = qIndex * 1000 + oIndex
        removeBtn.addTarget(self, action: #selector(tappedRemoveOption(_:)), for: .touchUpInside)
        removeBtn.isHidden = !showRemove
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 24).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 24).isActive = true

        row.addSubview(optField)
        row.addSubview(removeBtn)
        row.addSubview(dragHandle)
        NSLayoutConstraint.activate([
            optField.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            optField.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            optField.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -4),
            removeBtn.trailingAnchor.constraint(equalTo: dragHandle.leadingAnchor, constant: -6),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            dragHandle.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -8),
            dragHandle.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    // MARK: - Attachment Card

    private func buildAttachmentCard() -> UIView {
        let card = UIView()
        card.backgroundColor = cardBg
        card.layer.cornerRadius = 8
        card.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16)
        ])

        stack.addArrangedSubview(attachmentLabel(icon: "ic_cloud_upload_outline", text: "External"))
        stack.addArrangedSubview(uploadZone(icon: "ic_cloud_upload_outline", label: "Select file from local system", action: #selector(tappedExternalFile)))

        externalAttachmentsStack.axis = .vertical
        externalAttachmentsStack.spacing = 6
        stack.addArrangedSubview(externalAttachmentsStack)

        stack.addArrangedSubview(attachmentLabel(icon: "ic_folder_outline", text: "Internal", color: goldColor))
        stack.addArrangedSubview(uploadZone(icon: "ic_folder_outline", label: "Select from Path Vault", action: #selector(tappedVaultFile), tint: goldColor, isInternal: true))

        vaultAttachmentsStack.axis = .vertical
        vaultAttachmentsStack.spacing = 6
        stack.addArrangedSubview(vaultAttachmentsStack)

        return card
    }

    private func uploadZone(icon: String, label: String, action: Selector, tint: UIColor? = nil, isInternal: Bool = false) -> UIView {
        // Android: external bg #F8F8F8 / border #CCCCCC (or tint-colored when tint provided), internal bg #FFFBEE / border #E5C850
        let borderColor = isInternal ? goldColor : (tint ?? UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1))
        let bgColor = isInternal ? UIColor(red: 1.0, green: 0.984, blue: 0.933, alpha: 1) : UIColor(red: 0.973, green: 0.973, blue: 0.973, alpha: 1) // #FFFBEE / #F8F8F8

        let dashed = CAShapeLayer()
        dashed.strokeColor = borderColor.cgColor
        dashed.fillColor = UIColor.clear.cgColor
        dashed.lineDashPattern = [6, 4]
        dashed.lineWidth = 1.5

        let wrapper = UploadZoneView(dashed: dashed, borderColor: borderColor)
        wrapper.backgroundColor = bgColor
        wrapper.layer.cornerRadius = 10 // Android: 10dp corners
        wrapper.layer.masksToBounds = true
        wrapper.heightAnchor.constraint(equalToConstant: 92).isActive = true

        let image = (UIImage(named: icon) ?? UIImage(systemName: icon))?.withRenderingMode(.alwaysTemplate)
        let img = UIImageView(image: image)
        img.tintColor = tint ?? grayText // internal: goldColor (#E5C850), external: gray (#898989)
        img.contentMode = .scaleAspectFit
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 24).isActive = true
        img.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = tint ?? grayText
        lbl.numberOfLines = 2
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false

        wrapper.addSubview(img)
        wrapper.addSubview(lbl)
        NSLayoutConstraint.activate([
            img.centerXAnchor.constraint(equalTo: wrapper.centerXAnchor),
            img.topAnchor.constraint(equalTo: wrapper.topAnchor, constant: 18),
            lbl.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 8),
            lbl.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -8),
            lbl.centerXAnchor.constraint(equalTo: wrapper.centerXAnchor),
            lbl.topAnchor.constraint(equalTo: img.bottomAnchor, constant: 6)
        ])

        let tap = UITapGestureRecognizer(target: self, action: action)
        wrapper.addGestureRecognizer(tap)
        wrapper.isUserInteractionEnabled = true
        return wrapper
    }

    // Android FileIconResolver logic ported to iOS
    private func fileIconName(for fileName: String) -> String {
        let ext = (fileName as NSString).pathExtension.lowercased()
        switch ext {
        case "jpg","jpeg","png","gif","bmp","webp","heic","svg": return "ic_file_image"
        case "mp4","mkv","mov","avi","wmv","flv","webm","3gp","m4v": return "ic_file_video"
        case "mp3","wav","aac","ogg","flac","m4a","wma": return "ic_file_audio"
        case "pdf": return "ic_file_pdf"
        case "doc","docx","txt","rtf","odt": return "ic_file_doc"
        case "xls","xlsx","csv","ods": return "ic_file_sheet"
        case "ppt","pptx","odp": return "ic_file_slide"
        case "html","htm","xml","json","js","ts","kt","java","py","c","cpp","cs","php","css","sh": return "ic_file_code"
        case "zip","rar","7z","tar","gz": return "ic_file_archive"
        default: return "ic_file"
        }
    }

    private func addAttachmentRow(name: String, attachmentId: Int, isVault: Bool, size: Int? = nil) {
        let row = UIView()

        // Android: file type icon, 24dp, no tint override (colors baked in SVG)
        let icon = UIImageView(image: UIImage(named: fileIconName(for: name)))
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 24).isActive = true

        // Android: colorDarkText #212529, 13sp, ellipsize middle
        let lbl = UILabel()
        lbl.text = name
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = UIColor(red: 0.129, green: 0.145, blue: 0.161, alpha: 1) // #212529
        lbl.lineBreakMode = .byTruncatingMiddle
        lbl.translatesAutoresizingMaskIntoConstraints = false

        // Android: colorGrayMedium #898989, 12sp
        let sizeLbl = UILabel()
        if let s = size {
            if s < 1024 { sizeLbl.text = "\(s) B" }
            else if s < 1024 * 1024 { sizeLbl.text = String(format: "%.1f kB", Double(s) / 1024) }
            else { sizeLbl.text = String(format: "%.1f MB", Double(s) / (1024 * 1024)) }
        }
        sizeLbl.font = UIFont.systemFont(ofSize: 12)
        sizeLbl.textColor = grayText // #898989
        sizeLbl.translatesAutoresizingMaskIntoConstraints = false
        sizeLbl.setContentHuggingPriority(.required, for: .horizontal)
        sizeLbl.setContentCompressionResistancePriority(.required, for: .horizontal)

        // Android: ic_trash tinted colorError #E53935, 34dp touch target (20dp icon with 7dp padding)
        let removeBtn = UIButton(type: .custom)
        removeBtn.setImage(UIImage(named: "ic_trash")?.withRenderingMode(.alwaysTemplate), for: .normal)
        removeBtn.tintColor = UIColor(red: 0.898, green: 0.224, blue: 0.208, alpha: 1) // #E53935
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 34).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 34).isActive = true
        removeBtn.imageEdgeInsets = UIEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        removeBtn.tag = attachmentId
        removeBtn.addTarget(self,
            action: isVault ? #selector(removeVaultAttachment(_:)) : #selector(removeExternalAttachment(_:)),
            for: .touchUpInside)

        row.addSubview(icon)
        row.addSubview(lbl)
        row.addSubview(sizeLbl)
        row.addSubview(removeBtn)
        // Android: paddingVertical 8dp → row height wraps content with 16pt vertical padding
        NSLayoutConstraint.activate([
            row.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
            icon.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 10),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.trailingAnchor.constraint(equalTo: sizeLbl.leadingAnchor, constant: -8),
            sizeLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            sizeLbl.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -6),
            removeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        (isVault ? vaultAttachmentsStack : externalAttachmentsStack).addArrangedSubview(row)
    }

    // MARK: - Users Card

    private func buildUsersCard() -> UIView {
        let card = UIView()
        card.backgroundColor = cardBg
        card.layer.cornerRadius = 8
        card.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        let outerStack = UIStackView()
        outerStack.axis = .vertical
        outerStack.spacing = 12
        outerStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(outerStack)
        NSLayoutConstraint.activate([
            outerStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            outerStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            outerStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            outerStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16)
        ])

        // Grid rows: first row contains Add button + users side by side
        usersGridStack.axis = .vertical
        usersGridStack.spacing = 12
        outerStack.addArrangedSubview(usersGridStack)

        // Create first row with Add button as first item
        let addBtn = buildAddUserButton()
        addUserBtnWrapper = addBtn
        let firstRow = UIStackView()
        firstRow.axis = .horizontal
        firstRow.spacing = 16
        firstRow.alignment = .top
        firstRow.addArrangedSubview(addBtn)
        let firstRowSpacer = UIView()
        firstRowSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        firstRow.addArrangedSubview(firstRowSpacer)
        usersGridStack.addArrangedSubview(firstRow)

        return card
    }

    private func buildAddUserButton() -> UIView {
        let wrapper = UIStackView()
        wrapper.axis = .vertical
        wrapper.spacing = 6
        wrapper.alignment = .center
        wrapper.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedAddUser))
        wrapper.addGestureRecognizer(tap)

        // Gold dashed circle
        let circle = AddUserCircleView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.widthAnchor.constraint(equalToConstant: 56).isActive = true
        circle.heightAnchor.constraint(equalToConstant: 56).isActive = true

        let icon = UIImageView(image: UIImage(systemName: "plus"))
        icon.tintColor = goldColor
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: circle.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 22),
            icon.heightAnchor.constraint(equalToConstant: 22)
        ])

        let addLbl = UILabel()
        addLbl.text = "Add"
        addLbl.font = UIFont.systemFont(ofSize: 12)
        addLbl.textColor = darkText

        wrapper.addArrangedSubview(circle)
        wrapper.addArrangedSubview(addLbl)
        return wrapper
    }

    // MARK: - Delete Button

    private func buildDeleteButton() -> UIView {
        let btn = UIButton(type: .system)
        btn.setTitle("Delete Event", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
        btn.backgroundColor = UIColor.systemRed
        btn.layer.cornerRadius = 10
        btn.contentEdgeInsets = UIEdgeInsets(top: 14, left: 24, bottom: 14, right: 24)
        btn.addTarget(self, action: #selector(tappedDelete), for: .touchUpInside)
        return btn
    }

    // MARK: - Helpers

    private func attachmentLabel(icon: String, text: String, color: UIColor? = nil) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center

        let iconColor = color ?? tealColor
        let image = (UIImage(named: icon) ?? UIImage(systemName: icon))?.withRenderingMode(.alwaysTemplate)
        let img = UIImageView(image: image)
        img.tintColor = iconColor
        img.contentMode = .scaleAspectFit
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 16).isActive = true
        img.heightAnchor.constraint(equalToConstant: 16).isActive = true

        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = iconColor

        stack.addArrangedSubview(img)
        stack.addArrangedSubview(lbl)
        return stack
    }

    private func fieldLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.boldSystemFont(ofSize: 13)
        lbl.textColor = tealColor
        return lbl
    }

    private func fieldInput(textField: UITextField, placeholder: String, icon: String? = nil) -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 6
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor // #DBDBDB - matches Android bg_edittext stroke
        container.heightAnchor.constraint(equalToConstant: 44).isActive = true

        textField.placeholder = placeholder
        textField.font = UIFont.systemFont(ofSize: 14)
        textField.textColor = darkText
        textField.backgroundColor = .clear
        textField.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(textField)

        if let iconName = icon {
            let image = UIImage(named: iconName)?.withRenderingMode(.alwaysTemplate) ?? UIImage(systemName: iconName)
            let img = UIImageView(image: image)
            img.tintColor = grayText
            img.contentMode = .scaleAspectFit
            img.translatesAutoresizingMaskIntoConstraints = false
            img.widthAnchor.constraint(equalToConstant: 18).isActive = true
            img.heightAnchor.constraint(equalToConstant: 18).isActive = true
            container.addSubview(img)
            NSLayoutConstraint.activate([
                textField.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                textField.centerYAnchor.constraint(equalTo: container.centerYAnchor),
                textField.trailingAnchor.constraint(equalTo: img.leadingAnchor, constant: -8),
                img.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
                img.centerYAnchor.constraint(equalTo: container.centerYAnchor)
            ])
        } else {
            NSLayoutConstraint.activate([
                textField.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                textField.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
                textField.centerYAnchor.constraint(equalTo: container.centerYAnchor)
            ])
        }
        return container
    }

    private func stylePickerButton(_ btn: UIButton) {
        btn.setTitleColor(darkText, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        btn.contentHorizontalAlignment = .left
    }

    /// Builds a gold pill button matching Android `bg_create_step_button` layout.
    /// Uses a plain UIButton with a background UIView overlay — avoids UIButton.Configuration
    /// corner-radius conflicts and matches Android paddingH=12dp paddingV=6dp exactly.
    private func setupPillButton(_ btn: UIButton, title: String, icon: UIImage?, color: UIColor, action: Selector) {
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(color, for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 12)
        if let img = icon {
            btn.setImage(img.withRenderingMode(.alwaysTemplate), for: .normal)
            btn.tintColor = color
            // Push title 6pt right of icon
            btn.imageEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 6)
            btn.contentEdgeInsets = UIEdgeInsets(top: 7, left: 12, bottom: 7, right: 12)
        } else {
            btn.contentEdgeInsets = UIEdgeInsets(top: 7, left: 12, bottom: 7, right: 12)
        }
        btn.backgroundColor = goldColor
        // Fixed height so cornerRadius = height/2 always produces a perfect pill
        btn.heightAnchor.constraint(equalToConstant: 34).isActive = true
        btn.layer.cornerRadius = 17
        btn.clipsToBounds = true
        btn.addTarget(self, action: action, for: .touchUpInside)
    }

    private func divider() -> UIView {
        let v = UIView()
        v.backgroundColor = UIColor(white: 0.88, alpha: 1.0)
        v.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return v
    }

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

    private func updateTypeVisibility() {
        let isVote = eventType == "Vote"
        let isMeeting = eventType == "Meeting"
        meetingFieldsCard.isHidden = !isMeeting
        voteDescCard.isHidden = !isVote
        voteQuestionsCard.isHidden = !isVote
        voteScheduleCard.isHidden = !isVote
        voteScheduleSectionHeader?.isHidden = !isVote
        dueDateLabel?.isHidden = isVote
        dueDateCardView?.isHidden = isVote
        // Android: show(panelAttachment, !vote) — Attachment hidden for Vote events
        attachmentSectionHeader?.isHidden = isVote
        attachmentSectionCard?.isHidden = isVote

        // Also hide the VOTE QUESTIONS section header which is at a known position in mainStack
        if let mainStack = scrollContent.subviews.first as? UIStackView {
            var prevView: UIView?
            for view in mainStack.arrangedSubviews {
                if view == voteQuestionsCard {
                    prevView?.isHidden = !isVote
                    break
                }
                prevView = view
            }
        }
    }

    // MARK: - ViewModel Binding

    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message.isEmpty ? "Event saved successfully." : message)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    self?.navigationController?.popViewController(animated: true)
                }
            }
        }
        viewModel.onError = { [weak self] message in
            DispatchQueue.main.async { self?.showToast(message) }
        }
        viewModel.onDeleted = { [weak self] in
            DispatchQueue.main.async {
                self?.showToast("Event deleted.")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    self?.navigationController?.popViewController(animated: true)
                }
            }
        }
        viewModel.onColorTags = { [weak self] tags in
            DispatchQueue.main.async { self?.colorTags = tags }
        }
        viewModel.onLookups = { [weak self] data in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.repeatOptions = data.repeats ?? []
                self.alertOptions = data.alerts ?? []
                // Re-apply repeat/alert labels if detail already loaded
                if let detail = self.loadedDetail {
                    self.applyRepeatAlertLabels(from: detail)
                }
            }
        }
        viewModel.onEventDetail = { [weak self] detail in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.loadedDetail = detail
                self.populateForEdit(detail)
            }
        }
        viewModel.onPlaceSuggestions = { [weak self] predictions in
            DispatchQueue.main.async {
                self?.placeSuggestions = predictions
                self?.showLocationDropdown()
            }
        }
        viewModel.onPlaceDetails = { [weak self] details in
            DispatchQueue.main.async {
                self?.selectedPlace = details
                self?.txtLocation.text = details.address ?? details.name
                self?.hideLocationDropdown()
            }
        }
    }

    // MARK: - Scope View Population (detail mode)

    private func populateScopeView(from scope: EventScope) {
        guard let container = scopeContainerView else { return }
        // Rebuild chips inside the existing container
        // Find the chipsStack tag=99 set during makeScopeRow
        if let chipsStack = container.viewWithTag(99) as? UIStackView {
            chipsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
            func scopeChip(_ text: String, color: UIColor) -> UIView {
                let lbl = UILabel()
                lbl.text = "  \(text)  "
                lbl.font = UIFont.systemFont(ofSize: 12)
                lbl.textColor = .white
                lbl.backgroundColor = color
                lbl.layer.cornerRadius = 6
                lbl.layer.masksToBounds = true
                return lbl
            }
            func arrow() -> UILabel {
                let lbl = UILabel(); lbl.text = "›"
                lbl.font = UIFont.systemFont(ofSize: 14); lbl.textColor = grayText; return lbl
            }
            if let path = scope.path?.name, !path.isEmpty {
                chipsStack.addArrangedSubview(scopeChip(path, color: tealColor))
            }
            let targetType = scope.destination?.name != nil ? "destination" : (scope.track?.name != nil ? "track" : "path")
            if let track = scope.track?.name, !track.isEmpty, targetType != "path" {
                chipsStack.addArrangedSubview(arrow())
                chipsStack.addArrangedSubview(scopeChip(track, color: UIColor(red: 0.42, green: 0.60, blue: 0.47, alpha: 1)))
            }
            if let dest = scope.destination?.name, !dest.isEmpty, targetType == "destination" {
                chipsStack.addArrangedSubview(arrow())
                chipsStack.addArrangedSubview(scopeChip(dest, color: UIColor(red: 0.75, green: 0.47, blue: 0.26, alpha: 1)))
            }
        }
    }

    // MARK: - Form Editable State

    private func setFormEditable(_ editable: Bool) {
        isFormEditable = editable
        let alpha: CGFloat = editable ? 1.0 : 0.55

        // Text inputs
        txtEventName.isUserInteractionEnabled = editable
        txtMeetingLink.isUserInteractionEnabled = editable
        txtLocation.isUserInteractionEnabled = editable
        tvDescription.isEditable = editable
        txtExternalEmail.isUserInteractionEnabled = editable

        // Switches and pickers
        switchAllDay.isEnabled = editable
        btnStartDate.isEnabled = editable
        btnStartTime.isEnabled = editable
        btnEndDate.isEnabled = editable
        btnEndTime.isEnabled = editable
        btnRepeat.isEnabled = editable
        btnAlert.isEnabled = editable
        btnSecondAlert.isEnabled = editable

        // Color picker + provider
        viewColorDot.superview?.isUserInteractionEnabled = editable
        provIconBadge.superview?.superview?.isUserInteractionEnabled = editable

        // Event type radio
        eventTypeStack.isUserInteractionEnabled = editable
        eventTypeStack.alpha = alpha

        // Add user button — hidden completely when not editable (Android: only shown when canEditEvent)
        addUserBtnWrapper?.isHidden = !editable

        // Attachment upload zones — disable when read-only (Android: selectedFileAdapter.removable = canEdit)
        attachmentSectionCard?.isUserInteractionEnabled = editable

        // Dim entire form slightly when read-only
        scrollContent.alpha = editable ? 1.0 : 0.85
    }

    // MARK: - Populate for Edit

    private func populateForEdit(_ detail: EventDetailFull) {
        // Android logic: canEdit = owner && canEdit && !completed/cancelled
        let isOver = detail.status?.lowercased() == "completed" || detail.status?.lowercased() == "cancelled"
        let currentUserId = GGUtilites.getCurrentUser()?.id
        let isOwner = currentUserId != nil && currentUserId == detail.createdBy
        let canEdit = isOwner && (detail.canEdit ?? false) && !isOver

        lblTitle.text = canEdit ? "Edit Event" : "Event Details"
        btnSave.isHidden = !canEdit
        setFormEditable(canEdit)

        if let scope = detail.scope {
            populateScopeView(from: scope)
        }
        // Top-level IDs (Android pattern) take priority; fall back to nested scope refs
        eventPathId = detail.pathId ?? detail.scope?.path?.id
        eventTrackId = detail.trackId ?? detail.scope?.track?.id
        eventDestinationId = detail.destinationId ?? detail.scope?.destination?.id

        txtEventName.text = detail.title

        // Event type — lock after populating (Android: type can't be changed on existing events)
        if let type = detail.eventType, ["Meeting", "Reminder", "Vote"].contains(type) {
            eventType = type
            updateEventTypeRadio()
            updateTypeVisibility()
        }
        eventTypeStack.isUserInteractionEnabled = false
        eventTypeStack.alpha = 0.6

        // Color
        if let hex = detail.color {
            selectedColorHex = hex
            viewColorDot.backgroundColor = hexColor(hex)
        }
        selectedColorKey = detail.colorTagKey

        // Meeting
        if let meeting = detail.meeting {
            txtMeetingLink.text = meeting.link
            txtLocation.text = meeting.location
            if let provider = meeting.provider {
                meetingProvider = provider
                applyMeetingProviderIcon(provider)
            }
        }

        // Description
        tvDescription.text = detail.description

        // Due Date
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "HH:mm"
        let displayFmt = DateFormatter()
        displayFmt.dateFormat = "dd/MM/yyyy"
        let displayTimeFmt = DateFormatter()
        displayTimeFmt.dateFormat = "h:mm a"

        if let startStr = detail.dueDate?.startDate, let d = fmt.date(from: startStr) {
            startDate = d
            btnStartDate.setTitle(displayFmt.string(from: d), for: .normal)
        }
        if let endStr = detail.dueDate?.endDate, let d = fmt.date(from: endStr) {
            endDate = d
            btnEndDate.setTitle(displayFmt.string(from: d), for: .normal)
        }
        if let startTimeStr = detail.dueDate?.startTime, let d = timeFmt.date(from: startTimeStr) {
            startTime = d
            btnStartTime.setTitle(displayTimeFmt.string(from: d), for: .normal)
        }
        if let endTimeStr = detail.dueDate?.endTime, let d = timeFmt.date(from: endTimeStr) {
            endTime = d
            btnEndTime.setTitle(displayTimeFmt.string(from: d), for: .normal)
        }
        isAllDay = detail.dueDate?.isAllDay ?? false
        switchAllDay.isOn = isAllDay
        btnStartTime.isHidden = isAllDay
        btnEndTime.isHidden = isAllDay

        // Repeat / Alert — store raw IDs; labels applied fully by applyRepeatAlertLabels
        if let repeatId = detail.repeatFrequency {
            selectedRepeatId = repeatId
        }

        // Assigned Users
        for user in detail.assignedUsers ?? [] {
            if let uid = user.id, let name = user.name {
                assignedUsers.append((id: uid, name: name))
                addUserAvatar(name: name, userId: uid)
            }
        }

        // External Emails
        for email in detail.externalEmails ?? [] {
            externalEmails.append(email)
            addEmailChip(email)
        }

        // Existing Attachments (from API)
        // Android logic: sourceAttachmentId != null → vault/internal, null → external uploaded file
        for attachment in detail.attachments ?? [] {
            guard let id = attachment.id else { continue }
            let isVault = attachment.sourceAttachmentId != nil
            let name = attachment.fileName?.isEmpty == false ? attachment.fileName! : (attachment.documentName ?? "file")
            if !externalAttachmentIds.contains(id) && !vaultAttachmentIds.contains(id) {
                if isVault { vaultAttachmentIds.append(id) } else { externalAttachmentIds.append(id) }
                addAttachmentRow(name: name, attachmentId: id, isVault: isVault, size: attachment.size)
            }
        }

        // Vote Questions
        for q in detail.questions ?? [] {
            let opts = (q.options ?? []).map { VoteOptionDraft(id: $0.id, label: $0.label ?? "") }
            voteQuestions.append(VoteQuestionDraft(
                id: q.id,
                question: q.question ?? "",
                allowMultiple: q.allowMultiple,
                dontShowResults: false,
                options: opts
            ))
        }
        rebuildVoteQuestionsUI()

        // Vote Schedule: Android uses due_date.starts_at / due_date.ends_at for vote events
        // (the vote schedule IS the event due date range, mirrored into the vote schedule UI)
        let displayScheduleFmt = DateFormatter()
        displayScheduleFmt.dateFormat = "dd/MM/yyyy"
        let displayScheduleTimeFmt = DateFormatter()
        displayScheduleTimeFmt.dateFormat = "h:mm a"

        func parseISODate(_ str: String?) -> Date? {
            guard let s = str, !s.isEmpty else { return nil }
            let f1 = ISO8601DateFormatter(); f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = f1.date(from: s) { return d }
            let f2 = ISO8601DateFormatter(); f2.formatOptions = [.withInternetDateTime]
            if let d = f2.date(from: s) { return d }
            let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX")
            for fmt in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss"] {
                df.dateFormat = fmt; if let d = df.date(from: s) { return d }
            }
            return nil
        }

        if let start = parseISODate(detail.dueDate?.startsAt) {
            voteScheduleStart = start
            btnVoteStartDate.setTitle(displayScheduleFmt.string(from: start), for: .normal)
            btnVoteStartTime.setTitle(displayScheduleTimeFmt.string(from: start), for: .normal)
        }
        if let end = parseISODate(detail.dueDate?.endsAt) {
            voteScheduleEnd = end
            btnVoteEndDate.setTitle(displayScheduleFmt.string(from: end), for: .normal)
            btnVoteEndTime.setTitle(displayScheduleTimeFmt.string(from: end), for: .normal)
        }

        // If lookups already arrived, apply labels now; otherwise onLookups will do it
        if !repeatOptions.isEmpty || !alertOptions.isEmpty {
            applyRepeatAlertLabels(from: detail)
        }
    }

    private func applyRepeatAlertLabels(from detail: EventDetailFull) {
        if let repeatId = detail.repeatFrequency,
           let item = repeatOptions.first(where: { $0.id == repeatId }) {
            selectedRepeat = item.name ?? repeatId
            selectedRepeatId = repeatId
            btnRepeat.setTitle(item.name, for: .normal)
        }
        // Alert 1: match by minutes_before from alert.first (Android pattern)
        let noneLabel = "None"
        let alert1Slot = detail.alert?.first
        if let slot = alert1Slot, let minutes = slot.minutesBefore {
            let preset = alertOptions.first(where: { $0.minutes == minutes })
            selectedAlertId = preset?.id ?? ""
            selectedAlert = slot.label ?? preset?.name ?? noneLabel
            btnAlert.setTitle(selectedAlert, for: .normal)
        }
        // Alert 2: match by minutes_before from alert.second
        let alert2Slot = detail.alert?.second
        if let slot = alert2Slot, let minutes = slot.minutesBefore {
            let preset = alertOptions.first(where: { $0.minutes == minutes })
            selectedSecondAlertId = preset?.id ?? ""
            selectedSecondAlert = slot.label ?? preset?.name ?? noneLabel
            btnSecondAlert.setTitle(selectedSecondAlert, for: .normal)
        }
    }

    // MARK: - Actions

    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func tappedSave() {
        // 1. Name required (matches Android: error_event_name_required)
        let name = txtEventName.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !name.isEmpty else {
            showToast("Please enter an event name")
            txtEventName.becomeFirstResponder()
            return
        }

        // 2. Scope required in create mode (matches Android: error_step_target_missing)
        if case .create(_, let targetId, _, _, _) = mode, targetId == nil {
            showToast("Missing path context. Please reopen from a path.")
            return
        }

        // 3. End time must be after start (matches Android: error_event_end_before_start)
        if let start = startDate, let end = endDate, end < start {
            showToast("End time must be after the start time")
            return
        }

        // 4. Vote: validate questions, options, and schedule (matches Android: validateVote())
        if eventType == "Vote" {
            for q in voteQuestions {
                if q.question.trimmingCharacters(in: .whitespaces).isEmpty {
                    showToast("Enter the question for every vote")
                    return
                }
                let filledOptions = q.options.filter { !$0.label.trimmingCharacters(in: .whitespaces).isEmpty }
                if filledOptions.count < 2 {
                    showToast("Each question needs at least two options")
                    return
                }
            }
            // Vote schedule required
            guard let vsStart = voteScheduleStart else {
                showToast("Please select a start date for voting")
                return
            }
            guard let vsEnd = voteScheduleEnd else {
                showToast("Please select an end date for voting")
                return
            }
            if vsEnd <= vsStart {
                showToast("Vote end time must be after start time")
                return
            }
        }

        // Multipart needs [String: String] — build flat bracket-notation params
        var strParams: [String: String] = [
            "title": name,
            "event_type": eventType,
            "color": selectedColorHex
        ]
        if let key = selectedColorKey { strParams["color_tag_key"] = key }

        if eventType == "Meeting" {
            if let link = txtMeetingLink.text, !link.isEmpty {
                strParams["meeting_link"] = link
                strParams["meeting_provider"] = meetingProvider
            }
            if let location = txtLocation.text, !location.isEmpty {
                strParams["location"] = location
                if let lat = selectedPlace?.lat { strParams["lat"] = "\(lat)" }
                if let lng = selectedPlace?.lng { strParams["lng"] = "\(lng)" }
            }
        }

        if eventType == "Vote" {
            if let desc = tvDescription.text, !desc.isEmpty { strParams["description"] = desc }
            // Vote questions — bracket notation (multipart cannot send nested JSON arrays)
            for (qi, q) in voteQuestions.enumerated() {
                let base = "questions[\(qi)]"
                strParams["\(base)[question]"] = q.question
                strParams["\(base)[allow_multiple]"] = q.allowMultiple ? "1" : "0"
                strParams["\(base)[show_results]"] = q.dontShowResults ? "0" : "1"
                if let qId = q.id { strParams["\(base)[id]"] = "\(qId)" }
                for (oi, o) in q.options.enumerated() {
                    strParams["\(base)[options][\(oi)][label]"] = o.label
                    if let oId = o.id { strParams["\(base)[options][\(oi)][id]"] = "\(oId)" }
                }
            }
            // Vote schedule
            let isoFmt = ISO8601DateFormatter()
            isoFmt.formatOptions = [.withInternetDateTime]
            if let vs = voteScheduleStart { strParams["vote_starts_at"] = isoFmt.string(from: vs) }
            if let ve = voteScheduleEnd { strParams["vote_ends_at"] = isoFmt.string(from: ve) }
        }

        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "HH:mm"

        if let start = startDate {
            strParams["start_date"] = fmt.string(from: start)
            if !isAllDay, let st = startTime { strParams["start_time"] = timeFmt.string(from: st) }
        }
        if let end = endDate {
            strParams["end_date"] = fmt.string(from: end)
            if !isAllDay, let et = endTime { strParams["end_time"] = timeFmt.string(from: et) }
        }

        strParams["is_all_day"] = isAllDay ? "1" : "0"
        if let custom = selectedCustomRepeat {
            strParams["repeat_enabled"] = "1"
            strParams["repeat_frequency"] = custom.frequency.apiKey
            strParams["repeat_config[interval]"] = "\(custom.interval)"
            if custom.frequency == .weekly && !custom.weeklyDays.isEmpty {
                // sent as repeat_config[days_of_week][] array
                for day in custom.weeklyDays.sorted() {
                    // arrayParams handled below; store encoded
                    strParams["repeat_config[days_of_week][\(day)]"] = "\(day)"
                }
            }
        } else if !selectedRepeatId.isEmpty && selectedRepeatId != "never" {
            strParams["repeat"] = selectedRepeatId
        }
        if !selectedAlertId.isEmpty && selectedAlertId != "none" { strParams["alert_1"] = selectedAlertId }
        if !selectedSecondAlertId.isEmpty && selectedSecondAlertId != "none" { strParams["alert_2"] = selectedSecondAlertId }

        // Arrays in bracket notation
        for (i, email) in externalEmails.enumerated() {
            strParams["external_emails[\(i)]"] = email
        }
        for (i, user) in assignedUsers.enumerated() {
            strParams["user_ids[\(i)]"] = "\(user.id)"
        }
        // Vault (internal) attachment IDs
        for (i, id) in vaultAttachmentIds.enumerated() {
            strParams["internal_attachments[\(i)]"] = "\(id)"
        }

        if case .create(let targetType, let targetId, _, _, _) = mode {
            if let type = targetType { strParams["target_type"] = type }
            if let id = targetId { strParams["target_id"] = "\(id)" }
        }

        let files = selectedExternalFiles.map { $0.file }
        switch mode {
        case .create:
            viewModel.createEvent(params: strParams, files: files)
        case .detail(let eventId):
            viewModel.updateEvent(eventId: eventId, params: strParams, files: files)
        }
    }

    @objc private func tappedDelete() {
        guard case .detail(let eventId) = mode else { return }
        let alert = UIAlertController(title: "Delete Event", message: "Are you sure you want to delete this event?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.viewModel.deleteEvent(eventId: eventId)
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func eventTypeRadioTapped(_ sender: UIButton) {
        guard let typeName = sender.accessibilityLabel else { return }
        eventType = typeName
        updateEventTypeRadio()
        updateTypeVisibility()
    }

    @objc private func tappedColorPicker() {
        // Dismiss if already open
        if colorPickerOverlay != nil { dismissColorPopup(); return }

        // Use API tags or fall back to hardcoded palette
        struct FallbackTag { let key: String?; let hex: String? }
        let fallbackPalette: [ColorTag] = [
            "#E53935", "#D81B60", "#8E24AA", "#3949AB",
            "#1E88E5", "#039BE5", "#00ACC1", "#00897B",
            "#43A047", "#7CB342", "#F4511E", "#F6BF26"
        ].map { ColorTag(key: nil, hex: $0) }
        let tags = colorTags.isEmpty ? fallbackPalette : colorTags

        // Anchor: colorStack chip (superview of viewColorDot), converted to window coordinates
        guard let chipView = viewColorDot.superview,
              let window = view.window else { return }
        let chipFrame = chipView.convert(chipView.bounds, to: window)

        // Full-screen invisible overlay added to window so it sits above scroll view
        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        let overlayTap = UITapGestureRecognizer(target: self, action: #selector(dismissColorPopup))
        overlay.addGestureRecognizer(overlayTap)
        window.addSubview(overlay)
        colorPickerOverlay = overlay

        // Popup dimensions
        let popupW: CGFloat = 240
        let rowH: CGFloat = 44
        let vPad: CGFloat = 8
        let totalH = CGFloat(tags.count) * rowH + vPad * 2
        let popupH = min(totalH, 360)
        var popupX = chipFrame.maxX - popupW
        if popupX < 8 { popupX = 8 }
        let popupY = chipFrame.maxY + 4

        // Card container
        let popup = UIView(frame: CGRect(x: popupX, y: popupY, width: popupW, height: popupH))
        popup.backgroundColor = .white
        popup.layer.cornerRadius = 8
        popup.layer.borderWidth = 1
        popup.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor
        popup.layer.shadowColor = UIColor.black.cgColor
        popup.layer.shadowOpacity = 0.14
        popup.layer.shadowRadius = 8
        popup.layer.shadowOffset = CGSize(width: 0, height: 2)
        overlay.addSubview(popup)

        // Scroll view fills card
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: popupW, height: popupH))
        scroll.showsVerticalScrollIndicator = false
        scroll.layer.cornerRadius = 8
        scroll.clipsToBounds = true
        popup.addSubview(scroll)

        // Rows
        var yOff = vPad
        let hPad: CGFloat = 10
        let circleSize: CGFloat = 26
        for (i, tag) in tags.enumerated() {
            let btn = UIButton(type: .custom)
            btn.frame = CGRect(x: 0, y: yOff, width: popupW, height: rowH)
            btn.tag = i

            // Highlight background on press
            let hlView = UIView(frame: btn.bounds)
            hlView.backgroundColor = UIColor(white: 0.95, alpha: 1)
            hlView.isHidden = true
            hlView.tag = 777
            btn.addSubview(hlView)
            btn.addTarget(self, action: #selector(colorRowHighlight(_:)), for: .touchDown)
            btn.addTarget(self, action: #selector(colorRowUnhighlight(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
            btn.addTarget(self, action: #selector(colorTagRowTapped(_:)), for: .touchUpInside)

            // Colored circle
            let circle = UIView(frame: CGRect(x: hPad, y: (rowH - circleSize) / 2, width: circleSize, height: circleSize))
            circle.layer.cornerRadius = circleSize / 2
            circle.backgroundColor = hexColor(tag.hex ?? "#999999")
            circle.isUserInteractionEnabled = false
            btn.addSubview(circle)

            // Label
            let lbl = UILabel(frame: CGRect(x: hPad + circleSize + 12, y: 0, width: popupW - hPad - circleSize - 12 - hPad, height: rowH))
            lbl.text = tag.label ?? tag.key ?? tag.hex ?? "Color"
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = darkText
            lbl.isUserInteractionEnabled = false
            btn.addSubview(lbl)

            scroll.addSubview(btn)
            yOff += rowH
        }
        scroll.contentSize = CGSize(width: popupW, height: yOff + vPad)
    }

    @objc private func colorRowHighlight(_ sender: UIButton) {
        sender.viewWithTag(777)?.isHidden = false
    }

    @objc private func colorRowUnhighlight(_ sender: UIButton) {
        sender.viewWithTag(777)?.isHidden = true
    }

    @objc private func colorTagRowTapped(_ sender: UIButton) {
        let i = sender.tag
        let fallbackHexes = ["#E53935", "#D81B60", "#8E24AA", "#3949AB",
                              "#1E88E5", "#039BE5", "#00ACC1", "#00897B",
                              "#43A047", "#7CB342", "#F4511E", "#F6BF26"]
        let activeTags = colorTags.isEmpty
            ? fallbackHexes.map { ColorTag(key: nil, hex: $0) }
            : colorTags
        guard i < activeTags.count else { return }
        let tag = activeTags[i]
        selectedColorKey = tag.key
        selectedColorHex = tag.hex ?? "#4A93D2"
        viewColorDot.backgroundColor = hexColor(selectedColorHex)
        dismissColorPopup()
    }

    @objc private func dismissColorPopup() {
        colorPickerOverlay?.removeFromSuperview()
        colorPickerOverlay = nil
    }

    private func applyMeetingProviderIcon(_ name: String) {
        struct ProviderStyle {
            let color: UIColor
            let cornerRadius: CGFloat
            let icon: UIImage?
        }
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        let fileVideoIcon = UIImage(named: "ic_file_video")?.withRenderingMode(.alwaysTemplate)
        let styles: [String: ProviderStyle] = [
            "Google Meet": ProviderStyle(
                color: UIColor(red: 0.231, green: 0.541, blue: 0.243, alpha: 1),
                cornerRadius: 8,
                icon: fileVideoIcon
            ),
            "Zoom": ProviderStyle(
                color: UIColor(red: 0.290, green: 0.549, blue: 0.969, alpha: 1),
                cornerRadius: 16, // full circle
                icon: fileVideoIcon
            ),
            "Microsoft Teams": ProviderStyle(
                color: UIColor(red: 0.357, green: 0.373, blue: 0.780, alpha: 1),
                cornerRadius: 8,
                icon: UIImage(named: "ic_group")?.withRenderingMode(.alwaysTemplate)
            ),
            "Teams": ProviderStyle(
                color: UIColor(red: 0.357, green: 0.373, blue: 0.780, alpha: 1),
                cornerRadius: 8,
                icon: UIImage(named: "ic_group")?.withRenderingMode(.alwaysTemplate)
            ),
            "Custom Link": ProviderStyle(
                color: UIColor(red: 0.325, green: 0.408, blue: 0.471, alpha: 1),
                cornerRadius: 8,
                icon: UIImage(named: "ic_link")?.withRenderingMode(.alwaysTemplate)
            ),
            "Custom": ProviderStyle(
                color: UIColor(red: 0.325, green: 0.408, blue: 0.471, alpha: 1),
                cornerRadius: 8,
                icon: UIImage(named: "ic_link")?.withRenderingMode(.alwaysTemplate)
            )
        ]
        let style = styles[name] ?? styles["Custom Link"]!
        provIconBadge.backgroundColor = style.color
        provIconBadge.layer.cornerRadius = style.cornerRadius
        provIconImage.image = style.icon

        // Update placeholder to match selected provider — matches Android behavior
        let placeholders: [String: String] = [
            "Google Meet": "Paste Google Meet link",
            "Zoom": "Paste Zoom link",
            "Microsoft Teams": "Paste Teams link",
            "Teams": "Paste Teams link",
            "Custom Link": "Add meeting link",
            "Custom": "Add meeting link"
        ]
        txtMeetingLink.placeholder = placeholders[name] ?? "Add meeting link"
    }

    @objc private func tappedProvider() {
        if providerPickerOverlay != nil { dismissProviderPopup(); return }

        let options = ["Google Meet", "Zoom", "Microsoft Teams", "Custom Link"]
        guard let window = view.window else { return }

        // Anchor below the provIconBadge (chip area)
        let anchor = provIconBadge.superview ?? provIconBadge
        let anchorFrame = anchor.convert(anchor.bounds, to: window)

        // Full-screen invisible tap-to-dismiss overlay
        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissProviderPopup)))
        window.addSubview(overlay)
        providerPickerOverlay = overlay

        // Popup dimensions
        let rowH: CGFloat = 48
        let popupW: CGFloat = 200
        let popupH: CGFloat = CGFloat(options.count) * rowH

        // Position: right-align below the chip
        var popupX = anchorFrame.maxX - popupW
        if popupX < 8 { popupX = 8 }
        let popupY = anchorFrame.maxY + 4

        let popup = UIView(frame: CGRect(x: popupX, y: popupY, width: popupW, height: popupH))
        popup.backgroundColor = .white
        popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor
        popup.layer.shadowOpacity = 0.14
        popup.layer.shadowRadius = 8
        popup.layer.shadowOffset = CGSize(width: 0, height: 2)
        overlay.addSubview(popup)

        for (i, option) in options.enumerated() {
            let btn = UIButton(type: .custom)
            btn.frame = CGRect(x: 0, y: CGFloat(i) * rowH, width: popupW, height: rowH)
            btn.tag = i
            btn.setTitle(option, for: .normal)
            btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            btn.addTarget(self, action: #selector(providerRowTapped(_:)), for: .touchUpInside)

            // Divider below each row except last
            if i < options.count - 1 {
                let div = UIView(frame: CGRect(x: 16, y: rowH - 0.5, width: popupW - 32, height: 0.5))
                div.backgroundColor = UIColor(white: 0.90, alpha: 1)
                div.isUserInteractionEnabled = false
                btn.addSubview(div)
            }
            popup.addSubview(btn)
        }
    }

    @objc private func providerRowTapped(_ sender: UIButton) {
        let options = ["Google Meet", "Zoom", "Microsoft Teams", "Custom Link"]
        guard sender.tag < options.count else { dismissProviderPopup(); return }
        let chosen = options[sender.tag]
        meetingProvider = chosen
        applyMeetingProviderIcon(chosen)
        dismissProviderPopup()
    }

    @objc private func dismissProviderPopup() {
        providerPickerOverlay?.removeFromSuperview()
        providerPickerOverlay = nil
    }

    @objc private func allDayToggled() {
        isAllDay = switchAllDay.isOn
        btnStartTime.isHidden = isAllDay
        btnEndTime.isHidden = isAllDay
        if !isAllDay { applyDefaultTimesIfNeeded() }
    }

    private func applyDefaultTimesIfNeeded() {
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm a"
        if startTime == nil {
            var comps = Calendar.current.dateComponents([.year,.month,.day], from: startDate ?? Date())
            comps.hour = 0; comps.minute = 0
            startTime = Calendar.current.date(from: comps)
            btnStartTime.setTitle(fmt.string(from: startTime!), for: .normal)
        }
        if endTime == nil {
            var comps = Calendar.current.dateComponents([.year,.month,.day], from: endDate ?? Date())
            comps.hour = 23; comps.minute = 59
            endTime = Calendar.current.date(from: comps)
            btnEndTime.setTitle(fmt.string(from: endTime!), for: .normal)
        }
    }

    @objc private func tappedStartDate() { showDatePicker(for: .startDate) }
    @objc private func tappedStartTime() { showTimePicker(for: .startTime) }
    @objc private func tappedEndDate() { showDatePicker(for: .endDate) }
    @objc private func tappedEndTime() { showTimePicker(for: .endTime) }

    @objc private func tappedRepeat() {
        if repeatPickerOverlay != nil { dismissRepeatPopup(); return }

        // Android: API presets filtered of "Custom" + "Custom" hardcoded at bottom
        let presets: [(name: String, id: String)] = repeatOptions.isEmpty
            ? [("Never","never"),("Hourly","hourly"),("Daily","daily"),("Weekdays","weekdays"),
               ("Weekends","weekends"),("Weekly","weekly"),("Fortnightly","fortnightly"),
               ("Monthly","monthly"),("Every 3 Months","every_3_months"),
               ("Every 6 Months","every_6_months"),("Yearly","yearly")]
            : repeatOptions.compactMap { item in
                guard let name = item.name, let id = item.id,
                      !name.lowercased().contains("custom") else { return nil }
                return (name, id)
              }
        let items: [(name: String, id: String)] = presets + [("Custom", "custom")]

        guard let window = view.window else { return }
        let anchor = repeatAnchorView ?? btnRepeat
        let anchorFrame = anchor.convert(anchor.bounds, to: window)

        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissRepeatPopup)))
        window.addSubview(overlay)
        repeatPickerOverlay = overlay

        let rowHeight: CGFloat = 44
        let totalContentHeight = rowHeight * CGFloat(items.count)
        let maxPopupHeight: CGFloat = 300
        let popupHeight = min(totalContentHeight, maxPopupHeight)
        let popupWidth = anchorFrame.width > 0 ? anchorFrame.width : (window.bounds.width - 32)
        let popupLeft = anchorFrame.width > 0 ? anchorFrame.minX : 16

        // Prefer below anchor; flip above only if no room below
        var popupTop = anchorFrame.maxY + 2
        if popupTop + popupHeight > window.bounds.height - 24 {
            popupTop = max(24, anchorFrame.minY - popupHeight - 2)
        }

        let popup = UIView()
        popup.backgroundColor = .white
        popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor
        popup.layer.shadowOpacity = 0.15
        popup.layer.shadowRadius = 8
        popup.layer.shadowOffset = CGSize(width: 0, height: 4)
        popup.clipsToBounds = false
        popup.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(popup)

        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo: overlay.topAnchor, constant: popupTop),
            popup.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: popupLeft),
            popup.widthAnchor.constraint(equalToConstant: popupWidth),
            popup.heightAnchor.constraint(equalToConstant: popupHeight)
        ])

        // Scrollable container
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.clipsToBounds = true
        scrollView.layer.cornerRadius = 8
        popup.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: popup.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: popup.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: popup.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: popup.trailingAnchor)
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        for (index, item) in items.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(item.name, for: .normal)
            btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            btn.tag = index
            btn.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true
            btn.addTarget(self, action: #selector(repeatRowTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(btn)

            if index < items.count - 1 {
                let sep = UIView()
                sep.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
                sep.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
                stack.addArrangedSubview(sep)
            }
        }

        popup.accessibilityIdentifier = items.map { "\($0.name)|\($0.id)" }.joined(separator: ",")
    }

    @objc private func repeatRowTapped(_ sender: UIButton) {
        // btn → stack → scrollView → popup
        guard let popup = sender.superview?.superview?.superview,
              let encoded = popup.accessibilityIdentifier else { dismissRepeatPopup(); return }
        let items = encoded.split(separator: ",").map { pair -> (String, String) in
            let parts = pair.split(separator: "|", maxSplits: 1)
            return (String(parts[0]), parts.count > 1 ? String(parts[1]) : "")
        }
        guard sender.tag < items.count else { dismissRepeatPopup(); return }
        let chosen = items[sender.tag]
        dismissRepeatPopup()

        if chosen.1 == "custom" {
            showRepeatOptionsSheet()
            return
        }

        selectedRepeat = chosen.0
        selectedRepeatId = chosen.1
        selectedCustomRepeat = nil
        btnRepeat.setTitle(chosen.0, for: .normal)
    }

    @objc private func dismissRepeatPopup() {
        repeatPickerOverlay?.removeFromSuperview()
        repeatPickerOverlay = nil
    }

    // MARK: - Repeat Options Bottom Sheet

    private func showRepeatOptionsSheet() {
        if let r = selectedCustomRepeat {
            customRepeatFreq = r.frequency
            customRepeatInterval = r.interval
            customRepeatWeeklyDays = r.weeklyDays
            customRepeatMonthlyMode = r.monthlyMode
            customRepeatMonthlyDays = r.monthlyDays
            customRepeatMonthlyOrdinal = r.monthlyOrdinal
            customRepeatMonthlyWeekday = r.monthlyWeekday
            customRepeatYearlyMonths = r.yearlyMonths
        } else {
            customRepeatFreq = .weekly
            customRepeatInterval = 1
            customRepeatWeeklyDays = []
            customRepeatMonthlyMode = .each
            customRepeatMonthlyDays = []
            customRepeatMonthlyOrdinal = 0
            customRepeatMonthlyWeekday = 0
            customRepeatYearlyMonths = []
        }

        guard let window = view.window else { return }

        let dimOverlay = UIView(frame: window.bounds)
        dimOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dimOverlay.tag = 9801
        window.addSubview(dimOverlay)

        let sheet = UIView()
        sheet.backgroundColor = .white
        sheet.layer.cornerRadius = 20
        sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheet.translatesAutoresizingMaskIntoConstraints = false
        sheet.tag = 9802
        window.addSubview(sheet)
        repeatOptionsSheet = sheet

        let sheetBottom = sheet.bottomAnchor.constraint(equalTo: window.bottomAnchor)
        repeatOptionsSheetBottomConstraint = sheetBottom
        // Max height cap — content drives actual height via scrollView hugging (added after scrollView is built)
        let maxH = sheet.heightAnchor.constraint(lessThanOrEqualToConstant: window.bounds.height * 0.88)
        maxH.priority = .required
        NSLayoutConstraint.activate([
            sheet.leadingAnchor.constraint(equalTo: window.leadingAnchor),
            sheet.trailingAnchor.constraint(equalTo: window.trailingAnchor),
            sheetBottom, maxH
        ])

        // Header
        let header = UIView()
        header.backgroundColor = tealColor
        header.layer.cornerRadius = 20
        header.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        header.translatesAutoresizingMaskIntoConstraints = false
        sheet.addSubview(header)

        let titleLbl = UILabel()
        titleLbl.text = "Repeat Options"
        titleLbl.font = UIFont.boldSystemFont(ofSize: 17)
        titleLbl.textColor = .white
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(titleLbl)

        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtn.tintColor = .white
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        closeBtn.addTarget(self, action: #selector(dismissRepeatOptionsSheet), for: .touchUpInside)
        header.addSubview(closeBtn)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: sheet.topAnchor),
            header.leadingAnchor.constraint(equalTo: sheet.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: sheet.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 56),
            titleLbl.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            titleLbl.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeBtn.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            closeBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeBtn.widthAnchor.constraint(equalToConstant: 32),
            closeBtn.heightAnchor.constraint(equalToConstant: 32)
        ])

        // Scrollable body
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        sheet.addSubview(scrollView)

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 0
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        // Cancel + OK buttons (fixed at bottom of sheet)
        let cancelBtn = UIButton(type: .system)
        cancelBtn.setTitle("Cancel", for: .normal)
        cancelBtn.setTitleColor(.white, for: .normal)
        cancelBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        cancelBtn.backgroundColor = UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1)
        cancelBtn.layer.cornerRadius = 22
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false
        cancelBtn.addTarget(self, action: #selector(dismissRepeatOptionsSheet), for: .touchUpInside)
        sheet.addSubview(cancelBtn)

        let okBtn = UIButton(type: .system)
        okBtn.setTitle("OK", for: .normal)
        okBtn.setTitleColor(.white, for: .normal)
        okBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        okBtn.backgroundColor = tealColor
        okBtn.layer.cornerRadius = 22
        okBtn.translatesAutoresizingMaskIntoConstraints = false
        okBtn.addTarget(self, action: #selector(confirmRepeatOptions), for: .touchUpInside)
        sheet.addSubview(okBtn)

        let safeBottom = window.safeAreaInsets.bottom
        NSLayoutConstraint.activate([
            cancelBtn.leadingAnchor.constraint(equalTo: sheet.leadingAnchor, constant: 24),
            cancelBtn.heightAnchor.constraint(equalToConstant: 44),
            cancelBtn.bottomAnchor.constraint(equalTo: sheet.bottomAnchor, constant: -(safeBottom + 16)),
            okBtn.leadingAnchor.constraint(equalTo: cancelBtn.trailingAnchor, constant: 16),
            okBtn.trailingAnchor.constraint(equalTo: sheet.trailingAnchor, constant: -24),
            okBtn.heightAnchor.constraint(equalToConstant: 44),
            okBtn.widthAnchor.constraint(equalTo: cancelBtn.widthAnchor),
            okBtn.centerYAnchor.constraint(equalTo: cancelBtn.centerYAnchor),

            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: sheet.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: sheet.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: cancelBtn.topAnchor, constant: -12),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        // Let scrollView hug its content — sheet height grows with content, capped by maxH above
        let scrollHugs = scrollView.heightAnchor.constraint(equalTo: contentStack.heightAnchor)
        scrollHugs.priority = UILayoutPriority(rawValue: 999)
        scrollHugs.isActive = true

        // Helper to add padded section to contentStack
        func addSection(_ build: (UIStackView) -> Void) {
            let wrapper = UIStackView()
            wrapper.axis = .vertical
            wrapper.spacing = 8
            wrapper.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 8, right: 16)
            wrapper.isLayoutMarginsRelativeArrangement = true
            build(wrapper)
            contentStack.addArrangedSubview(wrapper)
        }

        // ---- Frequency section ----
        addSection { s in
            let lbl = UILabel(); lbl.text = "Frequency:"; lbl.font = .systemFont(ofSize: 14, weight: .medium); lbl.textColor = self.tealColor; s.addArrangedSubview(lbl)
            let btn = UIButton(type: .system)
            btn.setTitle(self.customRepeatFreq.label, for: .normal)
            btn.setTitleColor(self.darkText, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 15)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 36)
            btn.layer.borderWidth = 1; btn.layer.borderColor = UIColor(red:0.859,green:0.859,blue:0.859,alpha:1).cgColor
            btn.layer.cornerRadius = 6
            btn.heightAnchor.constraint(equalToConstant: 48).isActive = true
            btn.addTarget(self, action: #selector(self.tappedRepeatFrequency), for: .touchUpInside)
            let chev = UIImageView(image: UIImage(named:"ic_down_arrow")?.withRenderingMode(.alwaysTemplate))
            chev.tintColor = self.grayText; chev.contentMode = .scaleAspectFit; chev.isUserInteractionEnabled = false
            chev.translatesAutoresizingMaskIntoConstraints = false
            btn.addSubview(chev)
            NSLayoutConstraint.activate([chev.trailingAnchor.constraint(equalTo:btn.trailingAnchor,constant:-12), chev.centerYAnchor.constraint(equalTo:btn.centerYAnchor), chev.widthAnchor.constraint(equalToConstant:14), chev.heightAnchor.constraint(equalToConstant:14)])
            s.addArrangedSubview(btn)
            self.repeatFreqBtn = btn
        }

        // ---- Every section ----
        addSection { s in
            let lbl = UILabel(); lbl.text = "Every:"; lbl.font = .systemFont(ofSize: 14, weight: .medium); lbl.textColor = self.tealColor; s.addArrangedSubview(lbl)
            let row = UIStackView(); row.axis = .horizontal; row.spacing = 12; row.alignment = .center
            let field = UITextField()
            field.text = "\(self.customRepeatInterval)"; field.keyboardType = .numberPad
            field.font = .systemFont(ofSize: 16); field.textAlignment = .center; field.borderStyle = .none
            field.layer.borderWidth = 1; field.layer.borderColor = UIColor(red:0.859,green:0.859,blue:0.859,alpha:1).cgColor
            field.layer.cornerRadius = 6
            field.widthAnchor.constraint(equalToConstant: 80).isActive = true
            field.heightAnchor.constraint(equalToConstant: 48).isActive = true
            self.repeatEveryField = field
            let unitLbl = UILabel(); unitLbl.text = self.customRepeatFreq.unit; unitLbl.font = .systemFont(ofSize: 15); unitLbl.textColor = self.darkText
            self.repeatEveryUnitLbl = unitLbl
            row.addArrangedSubview(field); row.addArrangedSubview(unitLbl)
            s.addArrangedSubview(row)
        }

        // ---- Weekly section (day circles) ----
        let weeklySection = UIStackView()
        weeklySection.axis = .vertical; weeklySection.spacing = 8
        weeklySection.layoutMargins = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        weeklySection.isLayoutMarginsRelativeArrangement = true
        weeklySection.isHidden = customRepeatFreq != .weekly
        repeatWeeklySection = weeklySection

        let dayStack = UIStackView(); dayStack.axis = .horizontal; dayStack.distribution = .fillEqually; dayStack.spacing = 4
        let dayLabels = ["S","M","T","W","T","F","S"]
        repeatWeekDayBtns = []
        for (i, lbl) in dayLabels.enumerated() {
            let btn = UIButton(type: .custom)
            btn.setTitle(lbl, for: .normal)
            btn.setTitleColor(darkText, for: .normal); btn.setTitleColor(.white, for: .selected)
            btn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
            btn.backgroundColor = .white; btn.layer.cornerRadius = 20
            btn.layer.borderWidth = 1; btn.layer.borderColor = UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
            btn.isSelected = customRepeatWeeklyDays.contains(i)
            if btn.isSelected { btn.backgroundColor = tealColor; btn.layer.borderColor = tealColor.cgColor }
            btn.tag = i; btn.heightAnchor.constraint(equalTo: btn.widthAnchor).isActive = true
            btn.addTarget(self, action: #selector(repeatDayToggled(_:)), for: .touchUpInside)
            dayStack.addArrangedSubview(btn); repeatWeekDayBtns.append(btn)
        }
        dayStack.heightAnchor.constraint(equalToConstant: 40).isActive = true
        weeklySection.addArrangedSubview(dayStack)
        contentStack.addArrangedSubview(weeklySection)

        // ---- Monthly section ----
        let monthlySection = UIStackView()
        monthlySection.axis = .vertical; monthlySection.spacing = 10
        monthlySection.layoutMargins = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        monthlySection.isLayoutMarginsRelativeArrangement = true
        monthlySection.isHidden = customRepeatFreq != .monthly
        repeatMonthlySection = monthlySection

        // Android layout: Each (radio) → day grid → On the (radio) → pickers — all vertical
        let (eachRadioRow, eachCircleRef, eachLabelRef) = makeRadioRow(title: "Each", isOn: customRepeatMonthlyMode == .each, action: #selector(repeatMonthlyModeEach))
        repeatEachCircle = eachCircleRef; repeatEachLabel = eachLabelRef
        monthlySection.addArrangedSubview(eachRadioRow)

        // Day grid 1-31 (Each mode)
        let eachGrid = buildMonthDayGrid()
        eachGrid.isHidden = customRepeatMonthlyMode != .each
        repeatMonthlyEachGrid = eachGrid
        monthlySection.addArrangedSubview(eachGrid)

        // On the radio row
        let (onTheRadioRow, onTheCircleRef, onTheLabelRef) = makeRadioRow(title: "On the", isOn: customRepeatMonthlyMode == .onThe, action: #selector(repeatMonthlyModeOnThe))
        repeatOnTheCircle = onTheCircleRef; repeatOnTheLabel = onTheLabelRef
        monthlySection.addArrangedSubview(onTheRadioRow)

        // On the: ordinal + weekday row
        let onTheRow = buildMonthlyOnTheRow()
        onTheRow.isHidden = customRepeatMonthlyMode != .onThe
        repeatMonthlyOnTheRow = onTheRow
        monthlySection.addArrangedSubview(onTheRow)

        contentStack.addArrangedSubview(monthlySection)

        // ---- Yearly section (month grid) ----
        let yearlySection = UIStackView()
        yearlySection.axis = .vertical; yearlySection.spacing = 8
        yearlySection.layoutMargins = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        yearlySection.isLayoutMarginsRelativeArrangement = true
        yearlySection.isHidden = customRepeatFreq != .yearly
        repeatYearlySection = yearlySection

        let monthGrid = buildYearMonthGrid()
        yearlySection.addArrangedSubview(monthGrid)
        contentStack.addArrangedSubview(yearlySection)

        // Animate
        sheet.transform = CGAffineTransform(translationX: 0, y: 500)
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) { sheet.transform = .identity }
    }

    // Returns (containerView, circleView, labelView) for later appearance updates
    private func makeRadioRow(title: String, isOn: Bool, action: Selector) -> (UIView, UIView, UILabel) {
        let container = UIControl()
        container.translatesAutoresizingMaskIntoConstraints = false

        let circle = UIView()
        circle.layer.cornerRadius = 11
        circle.layer.borderWidth = 2
        circle.layer.borderColor = (isOn ? tealColor : UIColor(red:0.75,green:0.75,blue:0.75,alpha:1)).cgColor
        circle.backgroundColor = isOn ? tealColor : .white
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.widthAnchor.constraint(equalToConstant: 22).isActive = true
        circle.heightAnchor.constraint(equalToConstant: 22).isActive = true

        // White inner dot when selected
        let dot = UIView()
        dot.backgroundColor = .white
        dot.layer.cornerRadius = 4
        dot.alpha = isOn ? 1 : 0
        dot.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(dot)
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),
            dot.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            dot.centerYAnchor.constraint(equalTo: circle.centerYAnchor)
        ])

        let lbl = UILabel()
        lbl.text = title
        lbl.font = .systemFont(ofSize: 15, weight: isOn ? .semibold : .regular)
        lbl.textColor = isOn ? tealColor : darkText

        let row = UIStackView(arrangedSubviews: [circle, lbl])
        row.axis = .horizontal; row.spacing = 10; row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        row.isUserInteractionEnabled = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -6),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])
        container.addTarget(self, action: action, for: .touchUpInside)
        return (container, circle, lbl)
    }

    private func buildMonthDayGrid() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let cellSize: CGFloat = 36
        let cols = 7
        let rows = 5
        repeatMonthDayBtns = []
        for day in 1...31 {
            let col = (day - 1) % cols
            let row = (day - 1) / cols
            let btn = UIButton(type: .custom)
            btn.setTitle("\(day)", for: .normal)
            btn.setTitleColor(darkText, for: .normal); btn.setTitleColor(.white, for: .selected)
            btn.titleLabel?.font = .systemFont(ofSize: 12)
            btn.layer.cornerRadius = cellSize / 2; btn.layer.borderWidth = 1
            btn.layer.borderColor = UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
            btn.isSelected = customRepeatMonthlyDays.contains(day)
            if btn.isSelected { btn.backgroundColor = tealColor; btn.layer.borderColor = tealColor.cgColor }
            btn.tag = day
            btn.addTarget(self, action: #selector(repeatMonthDayToggled(_:)), for: .touchUpInside)
            btn.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(btn)
            NSLayoutConstraint.activate([
                btn.widthAnchor.constraint(equalToConstant: cellSize),
                btn.heightAnchor.constraint(equalToConstant: cellSize),
                btn.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: CGFloat(col) * (cellSize + 4)),
                btn.topAnchor.constraint(equalTo: container.topAnchor, constant: CGFloat(row) * (cellSize + 4))
            ])
            repeatMonthDayBtns.append(btn)
        }
        let totalH = CGFloat(rows) * (cellSize + 4)
        container.heightAnchor.constraint(equalToConstant: totalH).isActive = true
        return container
    }

    private func buildMonthlyOnTheRow() -> UIView {
        let stack = UIStackView(); stack.axis = .horizontal; stack.spacing = 8; stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false

        let ordinals = ["First","Second","Third","Fourth","Last"]
        let ordBtn = UIButton(type: .system)
        ordBtn.setTitle(ordinals[safe: customRepeatMonthlyOrdinal] ?? "First", for: .normal)
        ordBtn.setTitleColor(darkText, for: .normal); ordBtn.titleLabel?.font = .systemFont(ofSize: 14)
        ordBtn.contentHorizontalAlignment = .left; ordBtn.contentEdgeInsets = UIEdgeInsets(top:0,left:10,bottom:0,right:28)
        ordBtn.layer.borderWidth = 1; ordBtn.layer.borderColor = UIColor(red:0.859,green:0.859,blue:0.859,alpha:1).cgColor
        ordBtn.layer.cornerRadius = 6; ordBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        ordBtn.addTarget(self, action: #selector(tappedRepeatOrdinal), for: .touchUpInside)
        repeatOrdinalBtn = ordBtn

        let weekdays = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
        let wdBtn = UIButton(type: .system)
        wdBtn.setTitle(weekdays[safe: customRepeatMonthlyWeekday] ?? "Sunday", for: .normal)
        wdBtn.setTitleColor(darkText, for: .normal); wdBtn.titleLabel?.font = .systemFont(ofSize: 14)
        wdBtn.contentHorizontalAlignment = .left; wdBtn.contentEdgeInsets = UIEdgeInsets(top:0,left:10,bottom:0,right:28)
        wdBtn.layer.borderWidth = 1; wdBtn.layer.borderColor = UIColor(red:0.859,green:0.859,blue:0.859,alpha:1).cgColor
        wdBtn.layer.cornerRadius = 6; wdBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        wdBtn.addTarget(self, action: #selector(tappedRepeatWeekdayPicker), for: .touchUpInside)
        repeatWeekdayPickerBtn = wdBtn

        stack.addArrangedSubview(ordBtn); stack.addArrangedSubview(wdBtn)
        return stack
    }

    private func buildYearMonthGrid() -> UIView {
        let vStack = UIStackView(); vStack.axis = .vertical; vStack.spacing = 8
        let monthNames = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
        repeatMonthBtns = []
        var row: UIStackView?
        for (i, name) in monthNames.enumerated() {
            if i % 4 == 0 { row = UIStackView(); row!.axis = .horizontal; row!.spacing = 8; row!.distribution = .fillEqually; vStack.addArrangedSubview(row!) }
            let month = i + 1
            let btn = UIButton(type: .custom)
            btn.setTitle(name, for: .normal)
            btn.setTitleColor(darkText, for: .normal); btn.setTitleColor(.white, for: .selected)
            btn.titleLabel?.font = .systemFont(ofSize: 13)
            btn.layer.cornerRadius = 8; btn.layer.borderWidth = 1
            btn.layer.borderColor = UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
            btn.isSelected = customRepeatYearlyMonths.contains(month)
            if btn.isSelected { btn.backgroundColor = tealColor; btn.layer.borderColor = tealColor.cgColor }
            btn.tag = month; btn.heightAnchor.constraint(equalToConstant: 40).isActive = true
            btn.addTarget(self, action: #selector(repeatMonthToggled(_:)), for: .touchUpInside)
            row?.addArrangedSubview(btn); repeatMonthBtns.append(btn)
        }
        return vStack
    }

    private func updateRepeatSectionVisibility() {
        repeatWeeklySection?.isHidden = customRepeatFreq != .weekly
        repeatMonthlySection?.isHidden = customRepeatFreq != .monthly
        repeatYearlySection?.isHidden = customRepeatFreq != .yearly
    }

    private func updateMonthlyModeUI() {
        let isEach = customRepeatMonthlyMode == .each
        repeatMonthlyEachGrid?.isHidden = !isEach
        repeatMonthlyOnTheRow?.isHidden = isEach

        // Update "Each" radio appearance
        if let circle = repeatEachCircle {
            circle.backgroundColor = isEach ? tealColor : .white
            circle.layer.borderColor = (isEach ? tealColor : UIColor(red:0.75,green:0.75,blue:0.75,alpha:1)).cgColor
            circle.subviews.first?.alpha = isEach ? 1 : 0
        }
        repeatEachLabel?.textColor = isEach ? tealColor : darkText
        repeatEachLabel?.font = .systemFont(ofSize: 15, weight: isEach ? .semibold : .regular)

        // Update "On the" radio appearance
        if let circle = repeatOnTheCircle {
            circle.backgroundColor = !isEach ? tealColor : .white
            circle.layer.borderColor = (!isEach ? tealColor : UIColor(red:0.75,green:0.75,blue:0.75,alpha:1)).cgColor
            circle.subviews.first?.alpha = !isEach ? 1 : 0
        }
        repeatOnTheLabel?.textColor = !isEach ? tealColor : darkText
        repeatOnTheLabel?.font = .systemFont(ofSize: 15, weight: !isEach ? .semibold : .regular)

        // Update ordinal/weekday picker titles
        let ordinals = ["First","Second","Third","Fourth","Last"]
        let weekdays = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
        repeatOrdinalBtn?.setTitle(ordinals[safe: customRepeatMonthlyOrdinal] ?? "First", for: .normal)
        repeatWeekdayPickerBtn?.setTitle(weekdays[safe: customRepeatMonthlyWeekday] ?? "Sunday", for: .normal)
    }

    @objc private func tappedRepeatFrequency() {
        guard let freqBtn = repeatFreqBtn, let window = repeatOptionsSheet?.window else { return }
        repeatFreqOverlay?.removeFromSuperview()

        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissRepeatFreqOverlay)))
        window.addSubview(overlay)
        repeatFreqOverlay = overlay

        let options: [CustomRepeatFreq] = [.daily, .weekly, .monthly, .yearly]
        let rowH: CGFloat = 48
        let totalH = rowH * CGFloat(options.count)
        let anchorFrame = freqBtn.convert(freqBtn.bounds, to: window)

        let popup = UIView()
        popup.backgroundColor = .white; popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor; popup.layer.shadowOpacity = 0.15
        popup.layer.shadowRadius = 8; popup.layer.shadowOffset = CGSize(width:0,height:4)
        popup.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(popup)

        var popupTop = anchorFrame.maxY + 2
        if popupTop + totalH > window.bounds.height - 24 { popupTop = max(24, anchorFrame.minY - totalH - 2) }

        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo: overlay.topAnchor, constant: popupTop),
            popup.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: anchorFrame.minX),
            popup.widthAnchor.constraint(equalToConstant: anchorFrame.width),
            popup.heightAnchor.constraint(equalToConstant: totalH)
        ])

        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 0; stack.translatesAutoresizingMaskIntoConstraints = false
        popup.addSubview(stack)
        NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo:popup.topAnchor), stack.bottomAnchor.constraint(equalTo:popup.bottomAnchor), stack.leadingAnchor.constraint(equalTo:popup.leadingAnchor), stack.trailingAnchor.constraint(equalTo:popup.trailingAnchor)])

        for (i, freq) in options.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(freq.label, for: .normal); btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 14); btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top:0,left:16,bottom:0,right:16)
            btn.tag = i; btn.heightAnchor.constraint(equalToConstant: rowH).isActive = true
            btn.addTarget(self, action: #selector(repeatFreqSelected(_:)), for: .touchUpInside)
            stack.addArrangedSubview(btn)
            if i < options.count - 1 {
                let sep = UIView(); sep.backgroundColor = UIColor(red:0.9,green:0.9,blue:0.9,alpha:1)
                sep.heightAnchor.constraint(equalToConstant: 0.5).isActive = true; stack.addArrangedSubview(sep)
            }
        }
    }

    @objc private func repeatFreqSelected(_ sender: UIButton) {
        let options: [CustomRepeatFreq] = [.daily, .weekly, .monthly, .yearly]
        guard sender.tag < options.count else { dismissRepeatFreqOverlay(); return }
        customRepeatFreq = options[sender.tag]
        repeatFreqBtn?.setTitle(customRepeatFreq.label, for: .normal)
        repeatEveryUnitLbl?.text = customRepeatFreq.unit
        updateRepeatSectionVisibility()
        dismissRepeatFreqOverlay()
    }

    @objc private func dismissRepeatFreqOverlay() {
        repeatFreqOverlay?.removeFromSuperview()
        repeatFreqOverlay = nil
    }

    @objc private func repeatDayToggled(_ sender: UIButton) {
        sender.isSelected.toggle()
        sender.backgroundColor = sender.isSelected ? tealColor : .white
        sender.layer.borderColor = sender.isSelected ? tealColor.cgColor : UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
        if sender.isSelected { customRepeatWeeklyDays.insert(sender.tag) } else { customRepeatWeeklyDays.remove(sender.tag) }
    }

    @objc private func repeatMonthlyModeEach() {
        customRepeatMonthlyMode = .each; updateMonthlyModeUI()
    }

    @objc private func repeatMonthlyModeOnThe() {
        customRepeatMonthlyMode = .onThe; updateMonthlyModeUI()
    }

    @objc private func repeatMonthDayToggled(_ sender: UIButton) {
        sender.isSelected.toggle()
        sender.backgroundColor = sender.isSelected ? tealColor : .white
        sender.layer.borderColor = sender.isSelected ? tealColor.cgColor : UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
        if sender.isSelected { customRepeatMonthlyDays.insert(sender.tag) } else { customRepeatMonthlyDays.remove(sender.tag) }
        customRepeatMonthlyMode = .each; updateMonthlyModeUI()
    }

    @objc private func repeatMonthToggled(_ sender: UIButton) {
        sender.isSelected.toggle()
        sender.backgroundColor = sender.isSelected ? tealColor : .white
        sender.layer.borderColor = sender.isSelected ? tealColor.cgColor : UIColor(red:0.8,green:0.8,blue:0.8,alpha:1).cgColor
        if sender.isSelected { customRepeatYearlyMonths.insert(sender.tag) } else { customRepeatYearlyMonths.remove(sender.tag) }
    }

    @objc private func tappedRepeatOrdinal() {
        guard let btn = repeatOrdinalBtn, let window = repeatOptionsSheet?.window else { return }
        let options = ["First","Second","Third","Fourth","Last"]
        showRepeatSmallPopup(anchor: btn, options: options, window: window) { [weak self] idx in
            guard let self else { return }
            self.customRepeatMonthlyOrdinal = idx
            self.customRepeatMonthlyMode = .onThe
            self.repeatOrdinalBtn?.setTitle(options[safe: idx] ?? "First", for: .normal)
            self.updateMonthlyModeUI()
        }
    }

    @objc private func tappedRepeatWeekdayPicker() {
        guard let btn = repeatWeekdayPickerBtn, let window = repeatOptionsSheet?.window else { return }
        let options = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
        showRepeatSmallPopup(anchor: btn, options: options, window: window) { [weak self] idx in
            guard let self else { return }
            self.customRepeatMonthlyWeekday = idx
            self.customRepeatMonthlyMode = .onThe
            self.repeatWeekdayPickerBtn?.setTitle(options[safe: idx] ?? "Sunday", for: .normal)
            self.updateMonthlyModeUI()
        }
    }

    private func showRepeatSmallPopup(anchor: UIButton, options: [String], window: UIWindow, onSelect: @escaping (Int) -> Void) {
        repeatOrdinalOverlay?.removeFromSuperview()
        repeatSmallPopupCallback = onSelect

        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissRepeatSmallPopup)))
        window.addSubview(overlay)
        repeatOrdinalOverlay = overlay

        let rowH: CGFloat = 44
        let totalH = rowH * CGFloat(options.count)
        let anchorFrame = anchor.convert(anchor.bounds, to: window)
        var top = anchorFrame.maxY + 2
        if top + totalH > window.bounds.height - 24 { top = max(24, anchorFrame.minY - totalH - 2) }

        // Compute minimum width to fit the longest option text
        let font = UIFont.systemFont(ofSize: 14)
        let longestW = options.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let popupW = max(anchorFrame.width, longestW + 28) // 28 = 14pt padding each side
        // Keep popup inside window horizontally
        let popupX = min(anchorFrame.minX, window.bounds.width - popupW - 8)

        let popup = UIView()
        popup.backgroundColor = .white; popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor; popup.layer.shadowOpacity = 0.15
        popup.layer.shadowRadius = 8; popup.layer.shadowOffset = CGSize(width:0,height:4)
        popup.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(popup)
        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo:overlay.topAnchor,constant:top),
            popup.leadingAnchor.constraint(equalTo:overlay.leadingAnchor,constant:popupX),
            popup.widthAnchor.constraint(equalToConstant:popupW),
            popup.heightAnchor.constraint(equalToConstant:totalH)
        ])

        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 0; stack.translatesAutoresizingMaskIntoConstraints = false
        popup.addSubview(stack)
        NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo:popup.topAnchor), stack.bottomAnchor.constraint(equalTo:popup.bottomAnchor), stack.leadingAnchor.constraint(equalTo:popup.leadingAnchor), stack.trailingAnchor.constraint(equalTo:popup.trailingAnchor)])

        for (i, opt) in options.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(opt, for: .normal); btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 14); btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top:0,left:14,bottom:0,right:14)
            btn.tag = i; btn.heightAnchor.constraint(equalToConstant:rowH).isActive = true
            btn.addTarget(self, action: #selector(repeatSmallPopupItemTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(btn)
            if i < options.count - 1 {
                let sep = UIView(); sep.backgroundColor = UIColor(red:0.9,green:0.9,blue:0.9,alpha:1)
                sep.heightAnchor.constraint(equalToConstant:0.5).isActive = true; stack.addArrangedSubview(sep)
            }
        }
    }

    @objc private func repeatSmallPopupItemTapped(_ sender: UIButton) {
        let idx = sender.tag
        dismissRepeatSmallPopup()
        repeatSmallPopupCallback?(idx)
        repeatSmallPopupCallback = nil
    }

    @objc private func dismissRepeatSmallPopup() {
        repeatOrdinalOverlay?.removeFromSuperview()
        repeatOrdinalOverlay = nil
    }

    @objc private func confirmRepeatOptions() {
        let interval = max(1, Int(repeatEveryField?.text ?? "1") ?? 1)
        let rule = CustomRepeatRule(
            frequency: customRepeatFreq, interval: interval,
            weeklyDays: customRepeatWeeklyDays,
            monthlyMode: customRepeatMonthlyMode, monthlyDays: customRepeatMonthlyDays,
            monthlyOrdinal: customRepeatMonthlyOrdinal, monthlyWeekday: customRepeatMonthlyWeekday,
            yearlyMonths: customRepeatYearlyMonths
        )
        selectedCustomRepeat = rule
        selectedRepeatId = "custom"

        let unit = customRepeatFreq.unit.lowercased()
        var label = interval == 1 ? "Every \(unit)" : "Every \(interval) \(unit)s"
        switch customRepeatFreq {
        case .weekly where !customRepeatWeeklyDays.isEmpty:
            let dn = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
            label += " on " + customRepeatWeeklyDays.sorted().compactMap { dn[safe: $0] }.joined(separator: ", ")
        case .monthly:
            if customRepeatMonthlyMode == .onThe {
                let ord = ["First","Second","Third","Fourth","Last"][safe: customRepeatMonthlyOrdinal] ?? "First"
                let wd = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"][safe: customRepeatMonthlyWeekday] ?? "Sunday"
                label += " on the \(ord) \(wd)"
            } else if !customRepeatMonthlyDays.isEmpty {
                label += " on day " + customRepeatMonthlyDays.sorted().map { "\($0)" }.joined(separator: ", ")
            }
        case .yearly where !customRepeatYearlyMonths.isEmpty:
            let mn = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
            label += " in " + customRepeatYearlyMonths.sorted().compactMap { mn[safe: $0 - 1] }.joined(separator: ", ")
        default: break
        }
        selectedRepeat = label
        btnRepeat.setTitle(label, for: .normal)
        dismissRepeatOptionsSheet()
    }

    @objc private func dismissRepeatOptionsSheet() {
        repeatOrdinalOverlay?.removeFromSuperview(); repeatOrdinalOverlay = nil
        repeatFreqOverlay?.removeFromSuperview(); repeatFreqOverlay = nil
        if let window = view.window {
            window.subviews.filter { $0.tag == 9801 || $0.tag == 9802 }.forEach { $0.removeFromSuperview() }
        } else {
            repeatOptionsSheet?.superview?.subviews.filter { $0.tag == 9801 || $0.tag == 9802 }.forEach { $0.removeFromSuperview() }
        }
        repeatOptionsSheet = nil
        repeatOptionsSheetBottomConstraint = nil
    }

    @objc private func tappedAlert() { showAlertPicker(isSecond: false) }
    @objc private func tappedSecondAlert() { showAlertPicker(isSecond: true) }

    private func showAlertPicker(isSecond: Bool) {
        if alertPickerOverlay != nil {
            if alertPickerIsSecond == isSecond { dismissAlertPopup(); return }
            dismissAlertPopup()
        }
        alertPickerIsSecond = isSecond

        // Android structure: None (top) + API presets filtered of "Custom" + Custom (bottom)
        let presets: [(name: String, id: String)] = alertOptions.isEmpty
            ? [("5 minutes before","5"),("15 minutes before","15"),
               ("30 minutes before","30"),("1 hour before","60"),("2 hours before","120"),
               ("1 day before","1440"),("2 days before","2880"),
               ("1 week before","10080"),("1 month before","43200")]
            : alertOptions.compactMap { item in
                guard let name = item.name, let id = item.id,
                      !name.lowercased().contains("custom") else { return nil }
                return (name, id)
              }
        let items: [(name: String, id: String)] = [("None", "none")] + presets + [("Custom", "custom")]

        guard let window = view.window else { return }
        let anchor = isSecond ? (btnSecondAlert.superview ?? btnSecondAlert) : (btnAlert.superview ?? btnAlert)
        let anchorFrame = anchor.convert(anchor.bounds, to: window)

        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissAlertPopup)))
        window.addSubview(overlay)
        alertPickerOverlay = overlay

        let rowHeight: CGFloat = 44
        let totalHeight = rowHeight * CGFloat(items.count)
        let maxHeight: CGFloat = 320
        let popupHeight = min(totalHeight, maxHeight)
        let popupWidth = anchorFrame.width > 0 ? anchorFrame.width : 160

        var popupTop = anchorFrame.maxY + 2
        if popupTop + popupHeight > window.bounds.height - 24 {
            popupTop = max(24, anchorFrame.minY - popupHeight - 2)
        }

        let popup = UIView()
        popup.backgroundColor = .white
        popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor
        popup.layer.shadowOpacity = 0.15
        popup.layer.shadowRadius = 8
        popup.layer.shadowOffset = CGSize(width: 0, height: 4)
        popup.clipsToBounds = false
        popup.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(popup)

        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo: overlay.topAnchor, constant: popupTop),
            popup.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: anchorFrame.minX),
            popup.widthAnchor.constraint(equalToConstant: popupWidth),
            popup.heightAnchor.constraint(equalToConstant: popupHeight)
        ])

        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.clipsToBounds = true
        scrollView.layer.cornerRadius = 8
        popup.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: popup.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: popup.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: popup.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: popup.trailingAnchor)
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        for (index, item) in items.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(item.name, for: .normal)
            btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            btn.tag = index
            btn.heightAnchor.constraint(equalToConstant: rowHeight).isActive = true
            btn.addTarget(self, action: #selector(alertRowTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(btn)
            if index < items.count - 1 {
                let sep = UIView()
                sep.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
                sep.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
                stack.addArrangedSubview(sep)
            }
        }

        popup.accessibilityIdentifier = items.map { "\($0.name)|\($0.id)" }.joined(separator: ",")
    }

    @objc private func alertRowTapped(_ sender: UIButton) {
        guard let popup = sender.superview?.superview?.superview,
              let encoded = popup.accessibilityIdentifier else { dismissAlertPopup(); return }
        let items = encoded.split(separator: ",").map { pair -> (String, String) in
            let parts = pair.split(separator: "|", maxSplits: 1)
            return (String(parts[0]), parts.count > 1 ? String(parts[1]) : "")
        }
        guard sender.tag < items.count else { dismissAlertPopup(); return }
        let chosen = items[sender.tag]
        dismissAlertPopup()

        if chosen.1 == "custom" {
            showCustomAlertInput(isSecond: alertPickerIsSecond)
            return
        }

        if chosen.1 == "none" {
            if alertPickerIsSecond {
                selectedSecondAlert = ""
                selectedSecondAlertId = ""
                btnSecondAlert.setTitle("None", for: .normal)
            } else {
                selectedAlert = ""
                selectedAlertId = ""
                btnAlert.setTitle("None", for: .normal)
            }
            return
        }

        if alertPickerIsSecond {
            selectedSecondAlert = chosen.0
            selectedSecondAlertId = chosen.1
            btnSecondAlert.setTitle(chosen.0, for: .normal)
        } else {
            selectedAlert = chosen.0
            selectedAlertId = chosen.1
            btnAlert.setTitle(chosen.0, for: .normal)
        }
    }

    // MARK: - Custom Alert Bottom Sheet

    private let customAlertUnits: [(label: String, multiplier: Int)] = [
        ("minute before", 1),
        ("hour before", 60),
        ("day before", 1440),
        ("week before", 10080),
        ("month before", 43200),
        ("year before", 525600)
    ]
    private var customAlertSelectedUnit = 1  // index into customAlertUnits
    private var customAlertIsSecond = false
    private weak var customAlertSheet: UIView?
    private weak var customAlertTextField: UITextField?
    private weak var customAlertUnitBtn: UIButton?
    private weak var customAlertUnitOverlay: UIView?
    private var customAlertSheetBottomConstraint: NSLayoutConstraint?

    private func showCustomAlertInput(isSecond: Bool) {
        customAlertIsSecond = isSecond
        customAlertSelectedUnit = 1  // default "hour before"

        guard let window = view.window else { return }

        // Dim overlay
        let dimOverlay = UIView(frame: window.bounds)
        dimOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dimOverlay.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(dimOverlay)
        NSLayoutConstraint.activate([
            dimOverlay.topAnchor.constraint(equalTo: window.topAnchor),
            dimOverlay.bottomAnchor.constraint(equalTo: window.bottomAnchor),
            dimOverlay.leadingAnchor.constraint(equalTo: window.leadingAnchor),
            dimOverlay.trailingAnchor.constraint(equalTo: window.trailingAnchor)
        ])

        // Bottom sheet container
        let sheet = UIView()
        sheet.backgroundColor = .white
        sheet.layer.cornerRadius = 20
        sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheet.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sheet)
        let sheetBottom = sheet.bottomAnchor.constraint(equalTo: window.bottomAnchor)
        customAlertSheetBottomConstraint = sheetBottom
        NSLayoutConstraint.activate([
            sheet.leadingAnchor.constraint(equalTo: window.leadingAnchor),
            sheet.trailingAnchor.constraint(equalTo: window.trailingAnchor),
            sheetBottom
        ])
        customAlertSheet = sheet

        NotificationCenter.default.addObserver(self, selector: #selector(customAlertKeyboardWillShow(_:)),
                                               name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(customAlertKeyboardWillHide(_:)),
                                               name: UIResponder.keyboardWillHideNotification, object: nil)

        // Header
        let header = UIView()
        header.backgroundColor = tealColor
        header.layer.cornerRadius = 20
        header.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        header.translatesAutoresizingMaskIntoConstraints = false
        sheet.addSubview(header)

        let titleLbl = UILabel()
        titleLbl.text = "Custom Alert"
        titleLbl.font = UIFont.boldSystemFont(ofSize: 17)
        titleLbl.textColor = .white
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(titleLbl)

        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtn.tintColor = .white
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        closeBtn.addTarget(self, action: #selector(dismissCustomAlertSheet), for: .touchUpInside)
        header.addSubview(closeBtn)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: sheet.topAnchor),
            header.leadingAnchor.constraint(equalTo: sheet.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: sheet.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 56),
            titleLbl.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            titleLbl.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeBtn.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            closeBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeBtn.widthAnchor.constraint(equalToConstant: 32),
            closeBtn.heightAnchor.constraint(equalToConstant: 32)
        ])

        // Number input field
        let numField = UITextField()
        numField.text = "1"
        numField.keyboardType = .numberPad
        numField.font = UIFont.systemFont(ofSize: 16)
        numField.textAlignment = .center
        numField.borderStyle = .none
        numField.layer.borderWidth = 1
        numField.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor
        numField.layer.cornerRadius = 6
        numField.translatesAutoresizingMaskIntoConstraints = false
        sheet.addSubview(numField)
        customAlertTextField = numField

        // Unit dropdown button
        let unitBtn = UIButton(type: .system)
        unitBtn.setTitle(customAlertUnits[customAlertSelectedUnit].label, for: .normal)
        unitBtn.setTitleColor(darkText, for: .normal)
        unitBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15)
        unitBtn.contentHorizontalAlignment = .left
        unitBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 36)
        unitBtn.layer.borderWidth = 1
        unitBtn.layer.borderColor = UIColor(red: 0.859, green: 0.859, blue: 0.859, alpha: 1).cgColor
        unitBtn.layer.cornerRadius = 6
        unitBtn.translatesAutoresizingMaskIntoConstraints = false
        unitBtn.addTarget(self, action: #selector(tappedCustomAlertUnit), for: .touchUpInside)
        sheet.addSubview(unitBtn)
        customAlertUnitBtn = unitBtn

        let chevron = UIImageView(image: UIImage(named: "ic_down_arrow")?.withRenderingMode(.alwaysTemplate))
        chevron.tintColor = grayText
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.isUserInteractionEnabled = false
        unitBtn.addSubview(chevron)
        NSLayoutConstraint.activate([
            chevron.trailingAnchor.constraint(equalTo: unitBtn.trailingAnchor, constant: -12),
            chevron.centerYAnchor.constraint(equalTo: unitBtn.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 14),
            chevron.heightAnchor.constraint(equalToConstant: 14)
        ])

        // Cancel / OK buttons
        let cancelBtn = UIButton(type: .system)
        cancelBtn.setTitle("Cancel", for: .normal)
        cancelBtn.setTitleColor(.white, for: .normal)
        cancelBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        cancelBtn.backgroundColor = UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1)
        cancelBtn.layer.cornerRadius = 22
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false
        cancelBtn.addTarget(self, action: #selector(dismissCustomAlertSheet), for: .touchUpInside)
        sheet.addSubview(cancelBtn)

        let okBtn = UIButton(type: .system)
        okBtn.setTitle("OK", for: .normal)
        okBtn.setTitleColor(.white, for: .normal)
        okBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        okBtn.backgroundColor = tealColor
        okBtn.layer.cornerRadius = 22
        okBtn.translatesAutoresizingMaskIntoConstraints = false
        okBtn.addTarget(self, action: #selector(confirmCustomAlert), for: .touchUpInside)
        sheet.addSubview(okBtn)

        let safeBottom = window.safeAreaInsets.bottom
        NSLayoutConstraint.activate([
            numField.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 24),
            numField.leadingAnchor.constraint(equalTo: sheet.leadingAnchor, constant: 16),
            numField.widthAnchor.constraint(equalToConstant: 80),
            numField.heightAnchor.constraint(equalToConstant: 48),

            unitBtn.topAnchor.constraint(equalTo: numField.topAnchor),
            unitBtn.leadingAnchor.constraint(equalTo: numField.trailingAnchor, constant: 12),
            unitBtn.trailingAnchor.constraint(equalTo: sheet.trailingAnchor, constant: -16),
            unitBtn.heightAnchor.constraint(equalToConstant: 48),

        ])

        let btnStack = UIStackView(arrangedSubviews: [cancelBtn, okBtn])
        btnStack.axis = .horizontal
        btnStack.spacing = 16
        btnStack.distribution = .fillEqually
        btnStack.translatesAutoresizingMaskIntoConstraints = false
        sheet.addSubview(btnStack)
        NSLayoutConstraint.activate([
            btnStack.topAnchor.constraint(equalTo: numField.bottomAnchor, constant: 24),
            btnStack.leadingAnchor.constraint(equalTo: sheet.leadingAnchor, constant: 24),
            btnStack.trailingAnchor.constraint(equalTo: sheet.trailingAnchor, constant: -24),
            btnStack.heightAnchor.constraint(equalToConstant: 44),
            btnStack.bottomAnchor.constraint(equalTo: sheet.bottomAnchor, constant: -(safeBottom + 20))
        ])

        // Store dim overlay ref in sheet tag for removal
        dimOverlay.tag = 9901
        sheet.tag = 9902

        // Animate up
        sheet.transform = CGAffineTransform(translationX: 0, y: 300)
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) {
            sheet.transform = .identity
        }

        numField.becomeFirstResponder()
    }

    @objc private func tappedCustomAlertUnit() {
        guard let unitBtn = customAlertUnitBtn, let window = view.window else { return }

        // Dismiss any existing unit overlay
        customAlertUnitOverlay?.removeFromSuperview()

        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .clear
        overlay.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissUnitOverlay)))
        window.addSubview(overlay)
        customAlertUnitOverlay = overlay

        let rowH: CGFloat = 48
        let totalH = rowH * CGFloat(customAlertUnits.count)
        let anchorFrame = unitBtn.convert(unitBtn.bounds, to: window)

        let popup = UIView()
        popup.backgroundColor = .white
        popup.layer.cornerRadius = 8
        popup.layer.shadowColor = UIColor.black.cgColor
        popup.layer.shadowOpacity = 0.15
        popup.layer.shadowRadius = 8
        popup.layer.shadowOffset = CGSize(width: 0, height: 4)
        popup.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(popup)

        var popupTop = anchorFrame.minY - totalH - 4
        if popupTop < 24 { popupTop = anchorFrame.maxY + 4 }

        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo: overlay.topAnchor, constant: popupTop),
            popup.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: anchorFrame.minX),
            popup.widthAnchor.constraint(equalToConstant: anchorFrame.width),
            popup.heightAnchor.constraint(equalToConstant: totalH)
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        popup.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: popup.topAnchor),
            stack.bottomAnchor.constraint(equalTo: popup.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: popup.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: popup.trailingAnchor)
        ])

        for (i, unit) in customAlertUnits.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(unit.label, for: .normal)
            btn.setTitleColor(darkText, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            btn.tag = i
            btn.heightAnchor.constraint(equalToConstant: rowH).isActive = true
            btn.addTarget(self, action: #selector(customAlertUnitSelected(_:)), for: .touchUpInside)
            stack.addArrangedSubview(btn)
            if i < customAlertUnits.count - 1 {
                let sep = UIView()
                sep.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
                sep.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
                stack.addArrangedSubview(sep)
            }
        }
    }

    @objc private func customAlertUnitSelected(_ sender: UIButton) {
        customAlertSelectedUnit = sender.tag
        customAlertUnitBtn?.setTitle(customAlertUnits[sender.tag].label, for: .normal)
        dismissUnitOverlay()
    }

    @objc private func dismissUnitOverlay() {
        customAlertUnitOverlay?.removeFromSuperview()
        customAlertUnitOverlay = nil
    }

    @objc private func confirmCustomAlert() {
        customAlertTextField?.resignFirstResponder()
        let numText = customAlertTextField?.text ?? "1"
        let value = Int(numText) ?? 1
        let unit = customAlertUnits[customAlertSelectedUnit]
        let totalMinutes = value * unit.multiplier
        let label = "\(value) \(unit.label)"
        if customAlertIsSecond {
            selectedSecondAlert = label
            selectedSecondAlertId = String(totalMinutes)
            btnSecondAlert.setTitle(label, for: .normal)
        } else {
            selectedAlert = label
            selectedAlertId = String(totalMinutes)
            btnAlert.setTitle(label, for: .normal)
        }
        dismissCustomAlertSheet()
    }

    @objc private func customAlertKeyboardWillShow(_ notification: Notification) {
        guard let info = notification.userInfo,
              let kbFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
              let curveRaw = info[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int,
              let window = customAlertSheet?.window else { return }
        let kbHeight = kbFrame.height
        let safeBottom = window.safeAreaInsets.bottom
        let offset = -(kbHeight - safeBottom)
        let curve = UIView.AnimationOptions(rawValue: UInt(curveRaw << 16))
        UIView.animate(withDuration: duration, delay: 0, options: curve) {
            self.customAlertSheetBottomConstraint?.constant = offset
            window.layoutIfNeeded()
        }
    }

    @objc private func customAlertKeyboardWillHide(_ notification: Notification) {
        guard let info = notification.userInfo,
              let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
              let curveRaw = info[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int,
              let window = customAlertSheet?.window else { return }
        let curve = UIView.AnimationOptions(rawValue: UInt(curveRaw << 16))
        UIView.animate(withDuration: duration, delay: 0, options: curve) {
            self.customAlertSheetBottomConstraint?.constant = 0
            window.layoutIfNeeded()
        }
    }

    @objc private func dismissCustomAlertSheet() {
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIResponder.keyboardWillHideNotification, object: nil)
        customAlertTextField?.resignFirstResponder()
        dismissUnitOverlay()
        if let window = view.window {
            window.subviews.filter { $0.tag == 9901 || $0.tag == 9902 }.forEach { $0.removeFromSuperview() }
        } else {
            customAlertSheet?.superview?.subviews.filter { $0.tag == 9901 || $0.tag == 9902 }.forEach { $0.removeFromSuperview() }
        }
        customAlertSheet = nil
    }

    @objc private func dismissAlertPopup() {
        alertPickerOverlay?.removeFromSuperview()
        alertPickerOverlay = nil
    }

    @objc private func tappedAddEmail() {
        let emailInput = txtExternalEmail.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !emailInput.isEmpty else { return }
        let emailRegex = #"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        guard emailInput.range(of: emailRegex, options: .regularExpression) != nil else {
            // Android: sets editText.error — show inline error on field
            txtExternalEmail.layer.borderColor = UIColor.systemRed.cgColor
            txtExternalEmail.layer.borderWidth = 1
            txtExternalEmail.layer.cornerRadius = 4
            showToast("Enter a valid email address")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.txtExternalEmail.layer.borderWidth = 0
            }
            txtExternalEmail.becomeFirstResponder()
            return
        }
        let email = emailInput
        // Android: case-insensitive duplicate check
        guard !externalEmails.contains(where: { $0.caseInsensitiveCompare(email) == .orderedSame }) else {
            txtExternalEmail.text = ""
            return
        }
        externalEmails.append(email)
        txtExternalEmail.text = ""
        addEmailChip(email)
    }

    @objc private func tappedExternalFile() {
        currentQuestionFilePickerIndex = nil
        let picker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .image, .video, .spreadsheet, .presentation, .item], asCopy: true)
        } else {
            picker = UIDocumentPickerViewController(documentTypes: ["public.content", "public.data", "public.image", "com.adobe.pdf"], in: .import)
        }
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    @objc private func tappedVaultFile() {
        let vc = VaultPickerVC()
        if case .create(_, let targetId, _, _, _) = mode {
            vc.pathId = targetId
        } else {
            vc.pathId = eventPathId
        }
        vc.onFilesSelected = { [weak self] files in
            guard let self = self else { return }
            for file in files {
                guard !self.vaultAttachmentIds.contains(file.id) else { continue }
                self.vaultAttachmentIds.append(file.id)
                self.addAttachmentRow(name: file.name, attachmentId: file.id, isVault: true, size: file.size)
            }
        }
        present(vc, animated: true)
    }

    // Per-question external file picker
    @objc private func tappedQuestionExternalFile(_ gesture: UITapGestureRecognizer) {
        currentQuestionFilePickerIndex = gesture.view?.tag
        let picker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .image, .video, .spreadsheet, .presentation, .item], asCopy: true)
        } else {
            picker = UIDocumentPickerViewController(documentTypes: ["public.content", "public.data", "public.image", "com.adobe.pdf"], in: .import)
        }
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    // Per-question vault file picker
    @objc private func tappedQuestionVaultFile(_ gesture: UITapGestureRecognizer) {
        guard let qIndex = gesture.view?.tag, qIndex < voteQuestions.count else { return }
        let vc = VaultPickerVC()
        if case .create(_, let targetId, _, _, _) = mode {
            vc.pathId = targetId
        } else {
            vc.pathId = eventPathId
        }
        vc.onFilesSelected = { [weak self] files in
            guard let self = self else { return }
            for file in files {
                guard !self.voteQuestions[qIndex].vaultAttachments.contains(where: { $0.id == file.id }) else { continue }
                self.voteQuestions[qIndex].vaultAttachments.append((id: file.id, name: file.name))
                self.rebuildVoteQuestionsUI()
            }
        }
        present(vc, animated: true)
    }

    // Adds a row for a locally-picked file (not yet on server). Tag identifies it in selectedExternalFiles.
    private func addLocalFileRow(name: String, tag: Int, size: Int? = nil) {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: 40).isActive = true

        let icon = UIImageView(image: UIImage(named: fileIconName(for: name)))
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let nameLbl = UILabel()
        nameLbl.text = name
        nameLbl.font = UIFont.systemFont(ofSize: 13)
        nameLbl.textColor = UIColor(red: 0.129, green: 0.145, blue: 0.161, alpha: 1) // #212529
        nameLbl.lineBreakMode = .byTruncatingMiddle
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        let sizeLbl = UILabel()
        if let s = size {
            if s < 1024 { sizeLbl.text = "\(s) B" }
            else if s < 1024 * 1024 { sizeLbl.text = String(format: "%.1f kB", Double(s) / 1024) }
            else { sizeLbl.text = String(format: "%.1f MB", Double(s) / (1024 * 1024)) }
        }
        sizeLbl.font = UIFont.systemFont(ofSize: 12)
        sizeLbl.textColor = grayText
        sizeLbl.translatesAutoresizingMaskIntoConstraints = false
        sizeLbl.setContentHuggingPriority(.required, for: .horizontal)
        sizeLbl.setContentCompressionResistancePriority(.required, for: .horizontal)

        let removeBtn = UIButton(type: .custom)
        removeBtn.setImage(UIImage(named: "ic_trash")?.withRenderingMode(.alwaysTemplate), for: .normal)
        removeBtn.tintColor = UIColor(red: 0.898, green: 0.224, blue: 0.208, alpha: 1) // #E53935
        removeBtn.imageEdgeInsets = UIEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        removeBtn.tag = tag
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 34).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 34).isActive = true
        removeBtn.addTarget(self, action: #selector(removeLocalExternalFile(_:)), for: .touchUpInside)

        row.addSubview(icon)
        row.addSubview(nameLbl)
        row.addSubview(sizeLbl)
        row.addSubview(removeBtn)
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            removeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            nameLbl.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 10),
            nameLbl.trailingAnchor.constraint(equalTo: sizeLbl.leadingAnchor, constant: -8),
            nameLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            sizeLbl.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -6),
            sizeLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        externalAttachmentsStack.addArrangedSubview(row)
    }

    @objc private func removeLocalExternalFile(_ sender: UIButton) {
        selectedExternalFiles.removeAll { $0.tag == sender.tag }
        if let row = sender.superview {
            externalAttachmentsStack.removeArrangedSubview(row)
            row.removeFromSuperview()
        }
    }

    @objc private func removeExternalAttachment(_ sender: UIButton) {
        let attachId = sender.tag
        externalAttachmentIds.removeAll { $0 == attachId }
        if let row = sender.superview {
            externalAttachmentsStack.removeArrangedSubview(row)
            row.removeFromSuperview()
        }
        viewModel.deleteAttachment(attachmentId: attachId) { _ in }
    }

    @objc private func removeVaultAttachment(_ sender: UIButton) {
        let attachId = sender.tag
        vaultAttachmentIds.removeAll { $0 == attachId }
        if let row = sender.superview {
            vaultAttachmentsStack.removeArrangedSubview(row)
            row.removeFromSuperview()
        }
        viewModel.deleteAttachment(attachmentId: attachId) { _ in }
    }

    @objc private func tappedAddUser() {
        let vc = AddUserBottomSheetVC()
        vc.preSelectedUserIds = assignedUsers.map { $0.id }

        // Pass ONLY the relevant scope ID based on scope level (Android: targetId = when(level) {...})
        // Passing all three causes 403 when path is not the event's actual scope level.
        if case .create(let targetType, let targetId, _, _, _) = mode {
            switch targetType {
            case "path":        vc.scopePathId = targetId
            case "track":       vc.scopeTrackId = targetId
            case "destination": vc.scopeDestinationId = targetId
            default:            vc.scopePathId = targetId
            }
        } else {
            // Detail mode: use scope level from loaded detail (matches Android bindDetail logic)
            let level = loadedDetail?.scope?.level ?? "path"
            switch level {
            case "destination": vc.scopeDestinationId = eventDestinationId
            case "track":       vc.scopeTrackId = eventTrackId
            default:            vc.scopePathId = eventPathId
            }
        }
        vc.preAddedEmails = externalEmails
        vc.onUsersSelected = { [weak self] users, emails in
            guard let self = self else { return }
            if case .detail(let eventId) = self.mode {
                // Detail mode: sync additions/removals to server (Android: syncPeopleToServer)
                self.syncPeopleToServer(eventId: eventId, newUsers: users, newEmails: emails)
            } else {
                // Create mode: local only
                users.forEach { user in
                    guard let uid = user.userId else { return }
                    if !self.assignedUsers.contains(where: { $0.id == uid }) {
                        self.assignedUsers.append((id: uid, name: user.name ?? ""))
                        self.addUserAvatar(name: user.name ?? "?", userId: uid)
                    }
                }
                emails.forEach { email in
                    if !self.externalEmails.contains(where: { $0.caseInsensitiveCompare(email) == .orderedSame }) {
                        self.externalEmails.append(email)
                        self.addEmailChip(email)
                    }
                }
            }
        }
        present(vc, animated: true)
    }

    // MARK: - Sync People to Server (detail mode only — mirrors Android syncPeopleToServer)

    private func syncPeopleToServer(eventId: Int, newUsers: [MemberUser], newEmails: [String]) {
        let newUserIds = newUsers.compactMap { $0.userId }

        // Diff: added users
        let addedUsers = newUsers.filter { u in
            guard let uid = u.userId else { return false }
            return !assignedUsers.contains(where: { $0.id == uid })
        }
        // Diff: removed users
        let removedUsers = assignedUsers.filter { cur in
            !newUserIds.contains(cur.id)
        }
        // Diff: added emails
        let addedEmails = newEmails.filter { e in
            !externalEmails.contains(where: { $0.caseInsensitiveCompare(e) == .orderedSame })
        }
        // Diff: removed emails
        let removedEmails = externalEmails.filter { cur in
            !newEmails.contains(where: { $0.caseInsensitiveCompare(cur) == .orderedSame })
        }

        guard !addedUsers.isEmpty || !addedEmails.isEmpty || !removedUsers.isEmpty || !removedEmails.isEmpty else { return }

        APIClient.sharedInstance.showIndicator()
        let group = DispatchGroup()
        var anyError: String?

        // Add new users/emails
        if !addedUsers.isEmpty || !addedEmails.isEmpty {
            group.enter()
            viewModel.addEventUsers(
                eventId: eventId,
                userIds: addedUsers.compactMap { $0.userId },
                emails: addedEmails
            ) { [weak self] ok, msg in
                guard let self = self else { group.leave(); return }
                if ok {
                    addedUsers.forEach { u in
                        guard let uid = u.userId else { return }
                        self.assignedUsers.append((id: uid, name: u.name ?? ""))
                        self.addUserAvatar(name: u.name ?? "?", userId: uid)
                    }
                    addedEmails.forEach { email in
                        self.externalEmails.append(email)
                        self.addEmailChip(email)
                    }
                } else { anyError = msg }
                group.leave()
            }
        }

        // Remove users one by one
        for user in removedUsers {
            group.enter()
            viewModel.removeEventUser(eventId: eventId, userId: user.id) { [weak self] ok, msg in
                guard let self = self else { group.leave(); return }
                if ok {
                    self.assignedUsers.removeAll { $0.id == user.id }
                    self.removeUserAvatarFromGrid(userId: user.id)
                } else { anyError = msg }
                group.leave()
            }
        }

        // Remove emails one by one
        for email in removedEmails {
            group.enter()
            viewModel.removeExternalInvitee(eventId: eventId, email: email) { [weak self] ok, msg in
                guard let self = self else { group.leave(); return }
                if ok {
                    self.externalEmails.removeAll { $0.caseInsensitiveCompare(email) == .orderedSame }
                    self.removeEmailChipView(for: email)
                } else { anyError = msg }
                group.leave()
            }
        }

        group.notify(queue: .main) { [weak self] in
            APIClient.sharedInstance.hideIndicator()
            if let err = anyError { self?.showToast(err) }
        }
    }

    private func removeUserAvatarFromGrid(userId: Int) {
        for row in usersGridStack.arrangedSubviews.compactMap({ $0 as? UIStackView }) {
            for col in row.arrangedSubviews.compactMap({ $0 as? UIStackView }) {
                // col has container + nameLbl; container has circle + badge
                if let container = col.arrangedSubviews.first {
                    let hasBadge = container.subviews.compactMap({ $0 as? UIButton })
                        .contains(where: { $0.accessibilityIdentifier == "\(userId)" })
                    if hasBadge {
                        row.removeArrangedSubview(col); col.removeFromSuperview()
                        if row.arrangedSubviews.count == 1 {
                            usersGridStack.removeArrangedSubview(row); row.removeFromSuperview()
                        }
                        return
                    }
                }
            }
        }
    }

    private func removeEmailChipView(for email: String) {
        for chip in emailChipsStack.arrangedSubviews {
            if chip.subviews.compactMap({ $0 as? UIButton })
                .contains(where: { $0.accessibilityIdentifier == email }) {
                emailChipsStack.removeArrangedSubview(chip); chip.removeFromSuperview()
                return
            }
        }
    }

    // MARK: - Vote Questions Actions

    @objc private func tappedAddQuestion() {
        voteQuestions.append(VoteQuestionDraft(
            id: nil,
            question: "",
            allowMultiple: false,
            options: [VoteOptionDraft(id: nil, label: ""), VoteOptionDraft(id: nil, label: "")]
        ))
        rebuildVoteQuestionsUI()
    }

    @objc private func tappedDeleteQuestion(_ sender: UIButton) {
        let qIndex = sender.tag
        guard qIndex < voteQuestions.count else { return }
        voteQuestions.remove(at: qIndex)
        rebuildVoteQuestionsUI()
    }

    @objc private func tappedAddOption(_ sender: UIButton) {
        let qIndex = sender.tag
        guard qIndex < voteQuestions.count else { return }
        voteQuestions[qIndex].options.append(VoteOptionDraft(id: nil, label: ""))
        rebuildVoteQuestionsUI()
    }

    @objc private func tappedRemoveOption(_ sender: UIButton) {
        let qIndex = sender.tag / 1000
        let oIndex = sender.tag % 1000
        guard qIndex < voteQuestions.count, oIndex < voteQuestions[qIndex].options.count else { return }
        voteQuestions[qIndex].options.remove(at: oIndex)
        rebuildVoteQuestionsUI()
    }

    @objc private func questionTextChanged(_ sender: UITextField) {
        let qIndex = sender.tag / 1000
        guard qIndex < voteQuestions.count else { return }
        voteQuestions[qIndex].question = sender.text ?? ""
    }

    @objc private func optionTextChanged(_ sender: UITextField) {
        let qIndex = sender.tag / 1000
        let oIndex = sender.tag % 1000 - 1
        guard qIndex < voteQuestions.count, oIndex < voteQuestions[qIndex].options.count else { return }
        voteQuestions[qIndex].options[oIndex].label = sender.text ?? ""
    }

    @objc private func allowMultipleToggled(_ sender: UISwitch) {
        let qIndex = sender.tag
        guard qIndex < voteQuestions.count else { return }
        voteQuestions[qIndex].allowMultiple = sender.isOn
    }

    @objc private func dontShowResultsToggled(_ sender: UISwitch) {
        let qIndex = sender.tag - 500
        guard qIndex >= 0, qIndex < voteQuestions.count else { return }
        voteQuestions[qIndex].dontShowResults = sender.isOn
    }

    // MARK: - Vote Schedule Actions

    @objc private func tappedVoteStartDate() { showVoteDatePicker(isStart: true, isTime: false) }
    @objc private func tappedVoteStartTime() { showVoteDatePicker(isStart: true, isTime: true) }
    @objc private func tappedVoteEndDate() { showVoteDatePicker(isStart: false, isTime: false) }
    @objc private func tappedVoteEndTime() { showVoteDatePicker(isStart: false, isTime: true) }

    private func showVoteDatePicker(isStart: Bool, isTime: Bool) {
        let picker = UIDatePicker()
        picker.datePickerMode = isTime ? .time : .date
        if #available(iOS 13.4, *) { picker.preferredDatePickerStyle = .wheels }
        picker.date = (isStart ? voteScheduleStart : voteScheduleEnd) ?? Date()

        let title = isStart ? (isTime ? "Start Voting Time" : "Start Voting Date") : (isTime ? "End Voting Time" : "End Voting Date")
        let alert = UIAlertController(title: title, message: "\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
        alert.view.addSubview(picker)
        picker.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            picker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            picker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 8)
        ])
        alert.addAction(UIAlertAction(title: "Done", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let dateFmt = DateFormatter()
            dateFmt.dateFormat = "dd/MM/yyyy"
            let timeFmt = DateFormatter()
            timeFmt.dateFormat = "h:mm a"
            if isStart {
                if isTime {
                    self.btnVoteStartTime.setTitle(timeFmt.string(from: picker.date), for: .normal)
                    if self.voteScheduleStart == nil { self.voteScheduleStart = picker.date }
                } else {
                    self.voteScheduleStart = picker.date
                    self.btnVoteStartDate.setTitle(dateFmt.string(from: picker.date), for: .normal)
                }
            } else {
                if isTime {
                    self.btnVoteEndTime.setTitle(timeFmt.string(from: picker.date), for: .normal)
                    if self.voteScheduleEnd == nil { self.voteScheduleEnd = picker.date }
                } else {
                    self.voteScheduleEnd = picker.date
                    self.btnVoteEndDate.setTitle(dateFmt.string(from: picker.date), for: .normal)
                }
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - Date / Time Pickers
    private enum DatePickerTarget { case startDate, startTime, endDate, endTime }

    private func showDatePicker(for target: DatePickerTarget) {
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        if #available(iOS 13.4, *) { picker.preferredDatePickerStyle = .wheels }
        picker.date = (target == .startDate ? startDate : endDate) ?? Date()

        let alert = UIAlertController(
            title: target == .startDate ? "Start Date" : "End Date",
            message: "\n\n\n\n\n\n\n\n\n",
            preferredStyle: .actionSheet
        )
        alert.view.addSubview(picker)
        picker.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            picker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            picker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 8)
        ])
        alert.addAction(UIAlertAction(title: "Done", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let fmt = DateFormatter()
            fmt.dateFormat = "dd/MM/yyyy"
            if target == .startDate {
                self.startDate = picker.date
                self.btnStartDate.setTitle(fmt.string(from: picker.date), for: .normal)
            } else {
                self.endDate = picker.date
                self.btnEndDate.setTitle(fmt.string(from: picker.date), for: .normal)
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func showTimePicker(for target: DatePickerTarget) {
        let picker = UIDatePicker()
        picker.datePickerMode = .time
        if #available(iOS 13.4, *) { picker.preferredDatePickerStyle = .wheels }
        picker.date = (target == .startTime ? startTime : endTime) ?? Date()

        let alert = UIAlertController(
            title: target == .startTime ? "Start Time" : "End Time",
            message: "\n\n\n\n\n\n\n\n\n",
            preferredStyle: .actionSheet
        )
        alert.view.addSubview(picker)
        picker.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            picker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            picker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 8)
        ])
        alert.addAction(UIAlertAction(title: "Done", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let fmt = DateFormatter()
            fmt.dateFormat = "h:mm a"
            if target == .startTime {
                self.startTime = picker.date
                self.btnStartTime.setTitle(fmt.string(from: picker.date), for: .normal)
            } else {
                self.endTime = picker.date
                self.btnEndTime.setTitle(fmt.string(from: picker.date), for: .normal)
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - Email Chips

    private func addEmailChip(_ email: String) {
        // Android: bg_event_email_chip — #EAF3FD fill, 18dp corners, 1dp #C5DBF3 stroke
        let chip = UIView()
        chip.backgroundColor = UIColor(red: 0.918, green: 0.953, blue: 0.992, alpha: 1) // #EAF3FD
        chip.layer.cornerRadius = 18
        chip.layer.borderWidth = 1
        chip.layer.borderColor = UIColor(red: 0.773, green: 0.859, blue: 0.953, alpha: 1).cgColor // #C5DBF3
        chip.translatesAutoresizingMaskIntoConstraints = false

        // Android: ic_envelope_outline, 14dp x 14dp
        let envIcon = UIImageView(image: UIImage(named: "ic_envelope_outline")?.withRenderingMode(.alwaysTemplate))
        envIcon.tintColor = UIColor(red: 0.118, green: 0.227, blue: 0.541, alpha: 1) // #1E3A8A
        envIcon.contentMode = .scaleAspectFit
        envIcon.translatesAutoresizingMaskIntoConstraints = false
        envIcon.widthAnchor.constraint(equalToConstant: 14).isActive = true
        envIcon.heightAnchor.constraint(equalToConstant: 14).isActive = true

        // Android: text color #1E3A8A, size 13sp
        let lbl = UILabel()
        lbl.text = email
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = UIColor(red: 0.118, green: 0.227, blue: 0.541, alpha: 1) // #1E3A8A
        lbl.translatesAutoresizingMaskIntoConstraints = false

        chip.addSubview(envIcon)
        chip.addSubview(lbl)

        // Android: remove button only shown when canEditEvent (line 894 in CreateEventActivity.kt)
        if isFormEditable {
            let xBtn = UIButton(type: .custom)
            xBtn.backgroundColor = UIColor(red: 0.839, green: 0.267, blue: 0.247, alpha: 1) // #D6443F
            xBtn.layer.cornerRadius = 10
            xBtn.setImage(UIImage(named: "ic_close")?.withRenderingMode(.alwaysTemplate), for: .normal)
            xBtn.tintColor = .white
            xBtn.imageEdgeInsets = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
            xBtn.translatesAutoresizingMaskIntoConstraints = false
            xBtn.widthAnchor.constraint(equalToConstant: 20).isActive = true
            xBtn.heightAnchor.constraint(equalToConstant: 20).isActive = true
            chip.addSubview(xBtn)
            NSLayoutConstraint.activate([
                chip.heightAnchor.constraint(equalToConstant: 36),
                envIcon.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 12),
                envIcon.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
                lbl.leadingAnchor.constraint(equalTo: envIcon.trailingAnchor, constant: 8),
                lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
                lbl.trailingAnchor.constraint(lessThanOrEqualTo: xBtn.leadingAnchor, constant: -4),
                xBtn.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -8),
                xBtn.centerYAnchor.constraint(equalTo: chip.centerYAnchor)
            ])
            xBtn.accessibilityIdentifier = email
            xBtn.addTarget(self, action: #selector(removeEmailChip(_:)), for: .touchUpInside)
        } else {
            // View-only: no remove button, label can extend to right edge
            NSLayoutConstraint.activate([
                chip.heightAnchor.constraint(equalToConstant: 36),
                envIcon.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 12),
                envIcon.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
                lbl.leadingAnchor.constraint(equalTo: envIcon.trailingAnchor, constant: 8),
                lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
                lbl.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -12)
            ])
        }

        emailChipsStack.addArrangedSubview(chip)
    }

    @objc private func removeEmailChip(_ sender: UIButton) {
        guard let email = sender.accessibilityIdentifier else { return }
        externalEmails.removeAll { $0 == email }
        // sender.superview = chip (xBtn is direct child of chip)
        if let chip = sender.superview {
            emailChipsStack.removeArrangedSubview(chip)
            chip.removeFromSuperview()
        }
    }

    // MARK: - User Avatars

    private func addUserAvatar(name: String, userId: Int) {
        let initials = name.split(separator: " ").compactMap { $0.first.map { String($0) } }.prefix(2).joined()

        // Each user is a vertical column: container(circle+badge) + name
        let col = UIStackView()
        col.axis = .vertical
        col.spacing = 4
        col.alignment = .center

        // Container: 60x60 to allow badge overflow at top-right
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.widthAnchor.constraint(equalToConstant: 60).isActive = true
        container.heightAnchor.constraint(equalToConstant: 60).isActive = true

        // Avatar circle (56x56, offset to bottom-left for badge room)
        let circle = UIView()
        circle.backgroundColor = tealColor
        circle.layer.cornerRadius = 28
        circle.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(circle)
        NSLayoutConstraint.activate([
            circle.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            circle.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            circle.widthAnchor.constraint(equalToConstant: 56),
            circle.heightAnchor.constraint(equalToConstant: 56)
        ])

        let initLbl = UILabel()
        initLbl.text = initials.uppercased()
        initLbl.font = UIFont.boldSystemFont(ofSize: 16)
        initLbl.textColor = .white
        initLbl.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(initLbl)
        NSLayoutConstraint.activate([
            initLbl.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            initLbl.centerYAnchor.constraint(equalTo: circle.centerYAnchor)
        ])

        // Red delete badge at top-right — only shown when form is editable (Android: removable = canEditEvent)
        if isFormEditable {
            let badge = UIButton(type: .custom)
            badge.backgroundColor = UIColor(red: 0.898, green: 0.224, blue: 0.208, alpha: 1) // #E53935
            badge.layer.cornerRadius = 10
            let xConf = UIImage.SymbolConfiguration(pointSize: 8, weight: .bold)
            badge.setImage(UIImage(systemName: "xmark", withConfiguration: xConf), for: .normal)
            badge.tintColor = .white
            badge.accessibilityIdentifier = "\(userId)"
            badge.addTarget(self, action: #selector(removeUserBadgeTapped(_:)), for: .touchUpInside)
            badge.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(badge)
            NSLayoutConstraint.activate([
                badge.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                badge.topAnchor.constraint(equalTo: container.topAnchor),
                badge.widthAnchor.constraint(equalToConstant: 20),
                badge.heightAnchor.constraint(equalToConstant: 20)
            ])
        }

        let nameLbl = UILabel()
        nameLbl.text = name
        nameLbl.font = UIFont.systemFont(ofSize: 11)
        nameLbl.textColor = darkText
        nameLbl.textAlignment = .center
        nameLbl.numberOfLines = 1
        nameLbl.lineBreakMode = .byTruncatingTail
        nameLbl.widthAnchor.constraint(equalToConstant: 60).isActive = true

        col.addArrangedSubview(container)
        col.addArrangedSubview(nameLbl)

        // Add to grid rows (max 4 real items + 1 trailing spacer = 5 per row)
        // First row already has addBtn + spacer (count=2); each user added before spacer
        let maxPerRow = 5
        let lastRow = usersGridStack.arrangedSubviews.last as? UIStackView
        if let row = lastRow, row.arrangedSubviews.count < maxPerRow {
            row.insertArrangedSubview(col, at: row.arrangedSubviews.count - 1)
        } else {
            let newRow = UIStackView()
            newRow.axis = .horizontal
            newRow.spacing = 16
            newRow.alignment = .top
            newRow.addArrangedSubview(col)
            let spacer = UIView()
            spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
            newRow.addArrangedSubview(spacer)
            usersGridStack.addArrangedSubview(newRow)
        }
    }

    @objc private func removeUserBadgeTapped(_ sender: UIButton) {
        guard let idStr = sender.accessibilityIdentifier, let userId = Int(idStr) else { return }

        if case .detail(let eventId) = mode {
            // Detail mode: call DELETE API first, then update UI on success (Android pattern)
            APIClient.sharedInstance.showIndicator()
            viewModel.removeEventUser(eventId: eventId, userId: userId) { [weak self] ok, msg in
                APIClient.sharedInstance.hideIndicator()
                guard let self = self else { return }
                if ok {
                    self.assignedUsers.removeAll { $0.id == userId }
                    self.removeUserAvatarFromGrid(userId: userId)
                } else {
                    self.showToast(msg ?? "Failed to remove user")
                }
            }
        } else {
            // Create mode: local only
            assignedUsers.removeAll { $0.id == userId }
            if let container = sender.superview,
               let col = container.superview as? UIStackView,
               let row = col.superview as? UIStackView {
                row.removeArrangedSubview(col)
                col.removeFromSuperview()
                if row.arrangedSubviews.count == 1 {
                    usersGridStack.removeArrangedSubview(row)
                    row.removeFromSuperview()
                }
            }
        }
    }

}

// MARK: - AddUserCircleView (gold dashed circle)

private class AddUserCircleView: UIView {
    private let dashedLayer = CAShapeLayer()
    private let goldColor = UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = goldColor.withAlphaComponent(0.08)
        dashedLayer.strokeColor = goldColor.cgColor
        dashedLayer.fillColor = UIColor.clear.cgColor
        dashedLayer.lineDashPattern = [5, 3]
        dashedLayer.lineWidth = 1.5
        layer.addSublayer(dashedLayer)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        dashedLayer.frame = bounds
        dashedLayer.path = UIBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1)).cgPath
    }
}

// MARK: - UploadZoneView (dashed border)

private class UploadZoneView: UIView {
    private let dashedLayer: CAShapeLayer

    init(dashed: CAShapeLayer, borderColor: UIColor) {
        self.dashedLayer = dashed
        super.init(frame: .zero)
        layer.addSublayer(dashedLayer)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        dashedLayer.frame = bounds
        let path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: 8)
        dashedLayer.path = path.cgPath
    }
}

// MARK: - UITextFieldDelegate

extension CreateEventVC: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == txtExternalEmail { tappedAddEmail() }
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UIDocumentPickerDelegate

extension CreateEventVC: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url) else {
            showToast("Failed to read file")
            return
        }

        let fileName = url.lastPathComponent
        let fileSize = data.count
        let tag = nextLocalFileTag; nextLocalFileTag += 1

        if let qIndex = currentQuestionFilePickerIndex, qIndex < voteQuestions.count {
            // Route to the question's local file list
            currentQuestionFilePickerIndex = nil
            let file = MultipartFile(key: "questions[\(qIndex)][external_attachments][]", fileName: fileName, data: data, mimeType: url.mimeType)
            voteQuestions[qIndex].localExternalFiles.append((tag: tag, file: file))
            DispatchQueue.main.async { self.rebuildVoteQuestionsUI() }
        } else {
            // Event-level attachment
            currentQuestionFilePickerIndex = nil
            let file = MultipartFile(key: "external_attachments[]", fileName: fileName, data: data, mimeType: url.mimeType)
            selectedExternalFiles.append((tag: tag, file: file))
            DispatchQueue.main.async { self.addLocalFileRow(name: fileName, tag: tag, size: fileSize) }
        }
    }
}

// MARK: - URL mimeType helper

private extension URL {
    var mimeType: String {
        let ext = pathExtension.lowercased()
        switch ext {
        case "pdf": return "application/pdf"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "mp4": return "video/mp4"
        case "mov": return "video/quicktime"
        case "xlsx", "xls": return "application/vnd.ms-excel"
        case "docx", "doc": return "application/msword"
        case "pptx", "ppt": return "application/vnd.ms-powerpoint"
        default: return "application/octet-stream"
        }
    }
}

// MARK: - Location Dropdown TableView

extension CreateEventVC: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return placeSuggestions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PlaceCell", for: indexPath)
        let prediction = placeSuggestions[indexPath.row]
        cell.textLabel?.text = prediction.description ?? prediction.mainText
        cell.textLabel?.font = UIFont.systemFont(ofSize: 14)
        cell.textLabel?.numberOfLines = 2
        cell.imageView?.image = UIImage(systemName: "mappin")
        cell.imageView?.tintColor = grayText
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 48
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let prediction = placeSuggestions[indexPath.row]
        // Show text immediately while we fetch details
        txtLocation.text = prediction.description ?? prediction.mainText
        hideLocationDropdown()
        if let placeId = prediction.placeId {
            viewModel.getPlaceDetails(placeId: placeId)
        }
    }
}

private extension UIImage {
    func resized(to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in self.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - ClosureAction (bridges Swift closures to @objc UIControl target-action)

private final class ClosureAction: NSObject {
    static var key = "ClosureActionKey"
    private let action: () -> Void
    init(action: @escaping () -> Void) { self.action = action }
    @objc func invoke() { action() }
}
