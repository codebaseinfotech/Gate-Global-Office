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
}

// MARK: - CreateEventVC

class CreateEventVC: UIViewController {

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }
    private var cardBg: UIColor { .white }
    private var fieldBg: UIColor { UIColor(red: 0.957, green: 0.957, blue: 0.957, alpha: 1.0) }
    private var grayText: UIColor { UIColor(red: 0.502, green: 0.502, blue: 0.502, alpha: 1.0) }
    private var darkText: UIColor { UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1.0) }

    // MARK: - Mode & ViewModel
    private let mode: CreateEventMode
    private let viewModel = CreateEventVM()

    // MARK: - Form State
    private var eventType: String = "Meeting"
    private var selectedColorHex: String = "#4A93D2"
    private var selectedColorKey: String?
    private var meetingProvider: String = "Custom"
    private var isAllDay: Bool = false
    private var startDate: Date?
    private var endDate: Date?
    private var selectedRepeat: String = "Never"
    private var selectedRepeatId: String = "never"
    private var selectedAlert: String = "None"
    private var selectedAlertId: String = "none"
    private var selectedSecondAlert: String = "None"
    private var selectedSecondAlertId: String = "none"
    private var externalEmails: [String] = []
    private var assignedUsers: [(id: Int, name: String)] = []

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

    // Attachments — server-saved (detail mode, loaded from API)
    private var externalAttachmentIds: [Int] = []
    private var vaultAttachmentIds: [Int] = []
    private var eventPathId: Int?   // path ID resolved from scope (used for vault picker in detail mode)

    // Locally picked files (not yet uploaded — sent in create/update POST)
    private var selectedExternalFiles: [(tag: Int, file: MultipartFile)] = []
    private var nextLocalFileTag = 10_000

    // MARK: - Header
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblTitle = UILabel()
    private let btnSave = UIButton(type: .system)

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

    // MARK: - Vote Schedule
    private let voteScheduleCard = UIView()
    private let btnVoteStartDate = UIButton(type: .system)
    private let btnVoteStartTime = UIButton(type: .system)
    private let btnVoteEndDate = UIButton(type: .system)
    private let btnVoteEndTime = UIButton(type: .system)
    private weak var voteScheduleSectionHeader: UIView?
    private weak var addQuestionPillView: UIView?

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

        // Back button — gold pill with "< Back"
        btnBack.setTitle("< Back", for: .normal)
        btnBack.setTitleColor(UIColor(red: 0.18, green: 0.14, blue: 0.04, alpha: 1.0), for: .normal)
        btnBack.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        btnBack.backgroundColor = goldColor
        btnBack.layer.cornerRadius = 14
        btnBack.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        btnBack.addTarget(self, action: #selector(tappedBack), for: .touchUpInside)

        let isDetail = { if case .detail = self.mode { return true }; return false }()
        lblTitle.text = isDetail ? "Event Details" : "Create Event"
        lblTitle.textColor = darkText
        lblTitle.font = UIFont.boldSystemFont(ofSize: 17)
        lblTitle.textAlignment = .center

        // Save button — gold pill with "Save Event +"
        btnSave.setTitle("Save Event +", for: .normal)
        btnSave.setTitleColor(UIColor(red: 0.18, green: 0.14, blue: 0.04, alpha: 1.0), for: .normal)
        btnSave.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        btnSave.backgroundColor = goldColor
        btnSave.layer.cornerRadius = 14
        btnSave.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        btnSave.addTarget(self, action: #selector(tappedSave), for: .touchUpInside)

        [btnBack, lblTitle, btnSave].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            btnBack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            lblTitle.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            lblTitle.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            btnSave.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            btnSave.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14)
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

        // VOTE SCHEDULE section (Vote type only)
        let vsHeader = sectionHeader("Vote Schedule")
        voteScheduleSectionHeader = vsHeader
        mainStack.addArrangedSubview(vsHeader)
        buildVoteScheduleCard()
        mainStack.addArrangedSubview(voteScheduleCard)
        mainStack.setCustomSpacing(16, after: voteScheduleCard)

        // VOTE QUESTIONS section (Vote type only)
        mainStack.addArrangedSubview(sectionHeader("Vote Questions"))
        let vqCard = buildVoteQuestionsSection()
        mainStack.addArrangedSubview(vqCard)
        mainStack.setCustomSpacing(8, after: vqCard)

        // Add Question pill — outside the card, below it
        let pill = buildAddQuestionPill()
        addQuestionPillView = pill
        mainStack.addArrangedSubview(pill)
        mainStack.setCustomSpacing(16, after: pill)

        // ATTACHMENT section
        mainStack.addArrangedSubview(sectionHeader("Attachment"))
        let attachCard = buildAttachmentCard()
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
            // In detail mode, create a placeholder that will be populated later
            let container = UIView()
            container.isHidden = true
            scopeContainerView = container
            return container
        }
        guard let pathName = pathName, !pathName.isEmpty else { return nil }

        return makeScopeRow(pathName: pathName, trackName: trackName, destinationName: destinationName, targetType: targetType)
    }

    private func makeScopeRow(pathName: String, trackName: String?, destinationName: String?, targetType: String?) -> UIView {
        let row = UIView()

        let forLabel = UILabel()
        forLabel.text = "EVENT FOR"
        forLabel.font = UIFont.boldSystemFont(ofSize: 11)
        forLabel.textColor = grayText
        forLabel.setContentHuggingPriority(.required, for: .horizontal)
        forLabel.translatesAutoresizingMaskIntoConstraints = false

        let chipsStack = UIStackView()
        chipsStack.axis = .horizontal
        chipsStack.spacing = 4
        chipsStack.alignment = .center
        chipsStack.translatesAutoresizingMaskIntoConstraints = false

        func scopeChip(_ text: String, icon: String, color: UIColor) -> UIView {
            let wrapper = UIView()
            wrapper.backgroundColor = color
            wrapper.layer.cornerRadius = 6
            wrapper.layer.masksToBounds = true

            let img = UIImageView(image: UIImage(systemName: icon))
            img.tintColor = .white
            img.contentMode = .scaleAspectFit
            img.translatesAutoresizingMaskIntoConstraints = false
            img.widthAnchor.constraint(equalToConstant: 12).isActive = true
            img.heightAnchor.constraint(equalToConstant: 12).isActive = true

            let lbl = UILabel()
            lbl.text = text
            lbl.font = UIFont.systemFont(ofSize: 12)
            lbl.textColor = .white
            lbl.translatesAutoresizingMaskIntoConstraints = false

            wrapper.addSubview(img)
            wrapper.addSubview(lbl)
            NSLayoutConstraint.activate([
                img.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 7),
                img.centerYAnchor.constraint(equalTo: wrapper.centerYAnchor),
                lbl.leadingAnchor.constraint(equalTo: img.trailingAnchor, constant: 4),
                lbl.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -7),
                lbl.centerYAnchor.constraint(equalTo: wrapper.centerYAnchor),
                wrapper.heightAnchor.constraint(equalToConstant: 28)
            ])
            return wrapper
        }

        func arrow() -> UILabel {
            let lbl = UILabel()
            lbl.text = "›"
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = grayText
            return lbl
        }

        chipsStack.addArrangedSubview(scopeChip(pathName, icon: "arrow.triangle.branch", color: tealColor))
        if let track = trackName, !track.isEmpty, targetType != "path" {
            chipsStack.addArrangedSubview(arrow())
            chipsStack.addArrangedSubview(scopeChip(track, icon: "arrow.triangle.branch", color: UIColor(red: 0.42, green: 0.60, blue: 0.47, alpha: 1.0)))
        }
        if let dest = destinationName, !dest.isEmpty, targetType == "destination" {
            chipsStack.addArrangedSubview(arrow())
            chipsStack.addArrangedSubview(scopeChip(dest, icon: "mappin", color: UIColor(red: 0.75, green: 0.47, blue: 0.26, alpha: 1.0)))
        }

        row.addSubview(forLabel)
        row.addSubview(chipsStack)
        NSLayoutConstraint.activate([
            forLabel.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            forLabel.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            chipsStack.leadingAnchor.constraint(equalTo: forLabel.trailingAnchor, constant: 8),
            chipsStack.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor),
            chipsStack.topAnchor.constraint(equalTo: row.topAnchor, constant: 4),
            chipsStack.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -4),
            row.heightAnchor.constraint(greaterThanOrEqualToConstant: 36)
        ])
        return row
    }

    // MARK: - Vote Schedule Card

    private func buildVoteScheduleCard() {
        voteScheduleCard.backgroundColor = cardBg
        voteScheduleCard.layer.cornerRadius = 8
        voteScheduleCard.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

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

        let startRow = buildDateTimeRow(label: "Start Voting:", dateBtn: btnVoteStartDate, timeBtn: btnVoteStartTime)
        btnVoteStartDate.setTitle("Select", for: .normal)
        btnVoteStartDate.addTarget(self, action: #selector(tappedVoteStartDate), for: .touchUpInside)
        btnVoteStartTime.setTitle("", for: .normal)
        btnVoteStartTime.addTarget(self, action: #selector(tappedVoteStartTime), for: .touchUpInside)
        stack.addArrangedSubview(startRow)
        stack.addArrangedSubview(divider())

        let endRow = buildDateTimeRow(label: "End Voting:", dateBtn: btnVoteEndDate, timeBtn: btnVoteEndTime)
        btnVoteEndDate.setTitle("Select", for: .normal)
        btnVoteEndDate.addTarget(self, action: #selector(tappedVoteEndDate), for: .touchUpInside)
        btnVoteEndTime.setTitle("", for: .normal)
        btnVoteEndTime.addTarget(self, action: #selector(tappedVoteEndTime), for: .touchUpInside)
        stack.addArrangedSubview(endRow)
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
            stack.addArrangedSubview(divider())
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

        stack.addArrangedSubview(fieldLabel("Due Date"))
        stack.addArrangedSubview(buildDueDateCard())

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
            lbl.textColor = isSelected ? tealColor : darkText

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
                        lbl.textColor = isSelected ? tealColor : darkText
                    }
                }
            }
        }
    }

    private func buildNameRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor

        txtEventName.placeholder = "Add event name"
        txtEventName.font = UIFont.systemFont(ofSize: 14)
        txtEventName.textColor = darkText
        txtEventName.backgroundColor = .clear
        txtEventName.translatesAutoresizingMaskIntoConstraints = false

        viewColorDot.layer.cornerRadius = 10
        viewColorDot.backgroundColor = hexColor(selectedColorHex)
        viewColorDot.translatesAutoresizingMaskIntoConstraints = false
        viewColorDot.widthAnchor.constraint(equalToConstant: 20).isActive = true
        viewColorDot.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        chevron.tintColor = grayText
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.widthAnchor.constraint(equalToConstant: 12).isActive = true
        chevron.heightAnchor.constraint(equalToConstant: 12).isActive = true

        let colorStack = UIStackView(arrangedSubviews: [viewColorDot, chevron])
        colorStack.axis = .horizontal
        colorStack.spacing = 4
        colorStack.alignment = .center
        colorStack.backgroundColor = UIColor(white: 0.88, alpha: 1.0)
        colorStack.layer.cornerRadius = 6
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
        stack.addArrangedSubview(fieldInput(textField: txtLocation, placeholder: "Add location", icon: "mappin"))
    }

    private func buildMeetingLinkRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor

        txtMeetingLink.placeholder = "Add meeting link"
        txtMeetingLink.font = UIFont.systemFont(ofSize: 14)
        txtMeetingLink.textColor = darkText
        txtMeetingLink.backgroundColor = .clear
        txtMeetingLink.keyboardType = .URL
        txtMeetingLink.autocapitalizationType = .none
        txtMeetingLink.translatesAutoresizingMaskIntoConstraints = false

        // Provider badge: dark square with link icon only + separate chevron
        let provIconBg = UIView()
        provIconBg.backgroundColor = UIColor(white: 0.35, alpha: 1.0)
        provIconBg.layer.cornerRadius = 6
        provIconBg.translatesAutoresizingMaskIntoConstraints = false
        provIconBg.widthAnchor.constraint(equalToConstant: 32).isActive = true
        provIconBg.heightAnchor.constraint(equalToConstant: 32).isActive = true

        let linkIcon = UIImageView(image: UIImage(systemName: "link"))
        linkIcon.tintColor = .white
        linkIcon.contentMode = .scaleAspectFit
        linkIcon.translatesAutoresizingMaskIntoConstraints = false
        linkIcon.widthAnchor.constraint(equalToConstant: 16).isActive = true
        linkIcon.heightAnchor.constraint(equalToConstant: 16).isActive = true
        provIconBg.addSubview(linkIcon)
        NSLayoutConstraint.activate([
            linkIcon.centerXAnchor.constraint(equalTo: provIconBg.centerXAnchor),
            linkIcon.centerYAnchor.constraint(equalTo: provIconBg.centerYAnchor)
        ])

        let provChevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        provChevron.tintColor = darkText
        provChevron.contentMode = .scaleAspectFit
        provChevron.translatesAutoresizingMaskIntoConstraints = false
        provChevron.widthAnchor.constraint(equalToConstant: 16).isActive = true
        provChevron.heightAnchor.constraint(equalToConstant: 16).isActive = true

        // Hidden button for tap handling
        btnProvider.setTitle("", for: .normal)
        btnProvider.translatesAutoresizingMaskIntoConstraints = false
        btnProvider.addTarget(self, action: #selector(tappedProvider), for: .touchUpInside)

        let provStack = UIStackView(arrangedSubviews: [provIconBg, provChevron])
        provStack.axis = .horizontal
        provStack.spacing = 4
        provStack.alignment = .center
        provStack.translatesAutoresizingMaskIntoConstraints = false
        provStack.isUserInteractionEnabled = true
        let provTap = UITapGestureRecognizer(target: self, action: #selector(tappedProvider))
        provStack.addGestureRecognizer(provTap)

        container.addSubview(txtMeetingLink)
        container.addSubview(provStack)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            txtMeetingLink.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            txtMeetingLink.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            txtMeetingLink.trailingAnchor.constraint(equalTo: provStack.leadingAnchor, constant: -8),
            provStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            provStack.centerYAnchor.constraint(equalTo: container.centerYAnchor)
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
        card.layer.cornerRadius = 8
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor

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
        lbl.setContentCompressionResistancePriority(.required, for: .horizontal)

        stylePickerButton(dateBtn)
        stylePickerButton(timeBtn)
        dateBtn.translatesAutoresizingMaskIntoConstraints = false
        timeBtn.translatesAutoresizingMaskIntoConstraints = false

        row.addSubview(lbl)
        row.addSubview(dateBtn)
        row.addSubview(timeBtn)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            dateBtn.leadingAnchor.constraint(equalTo: lbl.trailingAnchor),
            dateBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            timeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            timeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor)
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
        btn.translatesAutoresizingMaskIntoConstraints = false

        let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        chevron.tintColor = grayText
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.widthAnchor.constraint(equalToConstant: 14).isActive = true
        chevron.heightAnchor.constraint(equalToConstant: 14).isActive = true

        row.addSubview(lbl)
        row.addSubview(btn)
        row.addSubview(chevron)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            btn.leadingAnchor.constraint(equalTo: lbl.trailingAnchor),
            btn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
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
            let container = UIView()
            container.backgroundColor = fieldBg
            container.layer.cornerRadius = 8
            container.layer.borderWidth = 1
            container.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor
            btn.translatesAutoresizingMaskIntoConstraints = false
            let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
            chevron.tintColor = grayText
            chevron.translatesAutoresizingMaskIntoConstraints = false
            chevron.widthAnchor.constraint(equalToConstant: 14).isActive = true
            chevron.heightAnchor.constraint(equalToConstant: 14).isActive = true
            container.addSubview(btn)
            container.addSubview(chevron)
            NSLayoutConstraint.activate([
                container.heightAnchor.constraint(equalToConstant: 44),
                btn.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                btn.centerYAnchor.constraint(equalTo: container.centerYAnchor),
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
        container.layer.cornerRadius = 8
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor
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

        emailChipsStack.axis = .horizontal
        emailChipsStack.spacing = 6
        emailChipsStack.alignment = .center
        stack.addArrangedSubview(emailChipsStack)

        return stack
    }

    // MARK: - Vote Questions Section

    private func buildVoteQuestionsSection() -> UIView {
        voteQuestionsCard.backgroundColor = cardBg
        voteQuestionsCard.layer.cornerRadius = 8
        voteQuestionsCard.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        voteQuestionsStack.axis = .vertical
        voteQuestionsStack.spacing = 16
        voteQuestionsStack.translatesAutoresizingMaskIntoConstraints = false
        voteQuestionsCard.addSubview(voteQuestionsStack)
        NSLayoutConstraint.activate([
            voteQuestionsStack.topAnchor.constraint(equalTo: voteQuestionsCard.topAnchor, constant: 16),
            voteQuestionsStack.bottomAnchor.constraint(equalTo: voteQuestionsCard.bottomAnchor, constant: -16),
            voteQuestionsStack.leadingAnchor.constraint(equalTo: voteQuestionsCard.leadingAnchor, constant: 16),
            voteQuestionsStack.trailingAnchor.constraint(equalTo: voteQuestionsCard.trailingAnchor, constant: -16)
        ])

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
        card.backgroundColor = fieldBg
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

        // Question header row: gray all-caps "QUESTION N" + X button
        let headerRow = UIStackView()
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center
        let qLabel = UILabel()
        qLabel.text = "QUESTION \(qIndex + 1)"
        qLabel.font = UIFont.boldSystemFont(ofSize: 11)
        qLabel.textColor = grayText
        let deleteQBtn = UIButton(type: .system)
        deleteQBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        deleteQBtn.tintColor = grayText
        deleteQBtn.tag = qIndex
        deleteQBtn.addTarget(self, action: #selector(tappedDeleteQuestion(_:)), for: .touchUpInside)
        headerRow.addArrangedSubview(qLabel)
        headerRow.addArrangedSubview(UIView()) // spacer
        headerRow.addArrangedSubview(deleteQBtn)
        stack.addArrangedSubview(headerRow)

        // Question text field
        let qField = UITextField()
        qField.text = voteQuestions[qIndex].question
        qField.placeholder = "Enter question"
        qField.font = UIFont.systemFont(ofSize: 14)
        qField.textColor = darkText
        qField.backgroundColor = .white
        qField.layer.cornerRadius = 6
        qField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        qField.leftViewMode = .always
        qField.heightAnchor.constraint(equalToConstant: 40).isActive = true
        qField.tag = qIndex * 1000
        qField.addTarget(self, action: #selector(questionTextChanged(_:)), for: .editingChanged)
        stack.addArrangedSubview(qField)

        // Options card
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

        for (oIndex, option) in voteQuestions[qIndex].options.enumerated() {
            if oIndex > 0 { optStack.addArrangedSubview(divider()) }
            let optRow = buildOptionRow(qIndex: qIndex, oIndex: oIndex, text: option.label)
            optStack.addArrangedSubview(optRow)
        }

        // Inline "Add Option" row at bottom of options card
        if voteQuestions[qIndex].options.isEmpty == false { optStack.addArrangedSubview(divider()) }
        let addOptRow = UIView()
        addOptRow.heightAnchor.constraint(equalToConstant: 40).isActive = true
        let addOptBtn = UIButton(type: .system)
        addOptBtn.setTitle("+ Add Option", for: .normal)
        addOptBtn.setTitleColor(tealColor, for: .normal)
        addOptBtn.titleLabel?.font = UIFont.systemFont(ofSize: 13)
        addOptBtn.tag = qIndex
        addOptBtn.addTarget(self, action: #selector(tappedAddOption(_:)), for: .touchUpInside)
        addOptBtn.translatesAutoresizingMaskIntoConstraints = false
        addOptRow.addSubview(addOptBtn)
        NSLayoutConstraint.activate([
            addOptBtn.leadingAnchor.constraint(equalTo: addOptRow.leadingAnchor, constant: 10),
            addOptBtn.centerYAnchor.constraint(equalTo: addOptRow.centerYAnchor)
        ])
        optStack.addArrangedSubview(addOptRow)
        stack.addArrangedSubview(optCard)

        // Allow Multiple toggle row (below options)
        let multiCard = UIView()
        multiCard.backgroundColor = .white
        multiCard.layer.cornerRadius = 6
        multiCard.layer.borderWidth = 1
        multiCard.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor
        multiCard.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let multiLabel = UILabel()
        multiLabel.text = "Allow multiple answers"
        multiLabel.font = UIFont.systemFont(ofSize: 13)
        multiLabel.textColor = darkText
        multiLabel.translatesAutoresizingMaskIntoConstraints = false
        let multiSwitch = UISwitch()
        multiSwitch.isOn = voteQuestions[qIndex].allowMultiple
        multiSwitch.onTintColor = tealColor
        multiSwitch.tag = qIndex
        multiSwitch.addTarget(self, action: #selector(allowMultipleToggled(_:)), for: .valueChanged)
        multiSwitch.translatesAutoresizingMaskIntoConstraints = false
        multiCard.addSubview(multiLabel)
        multiCard.addSubview(multiSwitch)
        NSLayoutConstraint.activate([
            multiLabel.leadingAnchor.constraint(equalTo: multiCard.leadingAnchor, constant: 12),
            multiLabel.centerYAnchor.constraint(equalTo: multiCard.centerYAnchor),
            multiSwitch.trailingAnchor.constraint(equalTo: multiCard.trailingAnchor, constant: -12),
            multiSwitch.centerYAnchor.constraint(equalTo: multiCard.centerYAnchor)
        ])
        stack.addArrangedSubview(multiCard)

        // "Don't show results" toggle (below allow multiple)
        let dontShowCard = UIView()
        dontShowCard.backgroundColor = .white
        dontShowCard.layer.cornerRadius = 6
        dontShowCard.layer.borderWidth = 1
        dontShowCard.layer.borderColor = UIColor(white: 0.88, alpha: 1).cgColor

        let dontShowLabel = UILabel()
        dontShowLabel.text = "Don't show results"
        dontShowLabel.font = UIFont.systemFont(ofSize: 13)
        dontShowLabel.textColor = darkText
        dontShowLabel.translatesAutoresizingMaskIntoConstraints = false

        let dontShowSubLabel = UILabel()
        dontShowSubLabel.text = "Emailed to voters when voting closes"
        dontShowSubLabel.font = UIFont.systemFont(ofSize: 11)
        dontShowSubLabel.textColor = grayText
        dontShowSubLabel.translatesAutoresizingMaskIntoConstraints = false

        let dontShowSwitch = UISwitch()
        dontShowSwitch.isOn = voteQuestions[qIndex].dontShowResults
        dontShowSwitch.onTintColor = tealColor
        dontShowSwitch.tag = qIndex + 500  // offset to distinguish from allowMultiple
        dontShowSwitch.addTarget(self, action: #selector(dontShowResultsToggled(_:)), for: .valueChanged)
        dontShowSwitch.translatesAutoresizingMaskIntoConstraints = false

        dontShowCard.addSubview(dontShowLabel)
        dontShowCard.addSubview(dontShowSubLabel)
        dontShowCard.addSubview(dontShowSwitch)
        NSLayoutConstraint.activate([
            dontShowLabel.leadingAnchor.constraint(equalTo: dontShowCard.leadingAnchor, constant: 12),
            dontShowLabel.topAnchor.constraint(equalTo: dontShowCard.topAnchor, constant: 10),
            dontShowSubLabel.leadingAnchor.constraint(equalTo: dontShowCard.leadingAnchor, constant: 12),
            dontShowSubLabel.topAnchor.constraint(equalTo: dontShowLabel.bottomAnchor, constant: 2),
            dontShowSubLabel.bottomAnchor.constraint(equalTo: dontShowCard.bottomAnchor, constant: -10),
            dontShowSwitch.trailingAnchor.constraint(equalTo: dontShowCard.trailingAnchor, constant: -12),
            dontShowSwitch.centerYAnchor.constraint(equalTo: dontShowCard.centerYAnchor)
        ])
        stack.addArrangedSubview(dontShowCard)

        return card
    }

    private func buildOptionRow(qIndex: Int, oIndex: Int, text: String) -> UIView {
        let row = UIView()
        row.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let optField = UITextField()
        optField.text = text
        optField.placeholder = "Option \(oIndex + 1)"
        optField.font = UIFont.systemFont(ofSize: 13)
        optField.textColor = darkText
        optField.backgroundColor = .clear
        optField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        optField.leftViewMode = .always
        optField.tag = qIndex * 1000 + oIndex + 1
        optField.addTarget(self, action: #selector(optionTextChanged(_:)), for: .editingChanged)
        optField.translatesAutoresizingMaskIntoConstraints = false

        // Gray circle X button
        let removeBtn = UIButton(type: .system)
        removeBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        removeBtn.tintColor = UIColor(white: 0.70, alpha: 1)
        removeBtn.tag = qIndex * 1000 + oIndex
        removeBtn.addTarget(self, action: #selector(tappedRemoveOption(_:)), for: .touchUpInside)
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 22).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 22).isActive = true

        row.addSubview(optField)
        row.addSubview(removeBtn)
        NSLayoutConstraint.activate([
            optField.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            optField.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            optField.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -6),
            removeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -8),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor)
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

        stack.addArrangedSubview(attachmentLabel(icon: "icloud.and.arrow.up", text: "External"))
        stack.addArrangedSubview(uploadZone(icon: "icloud.and.arrow.up", label: "Select file from local system", action: #selector(tappedExternalFile)))

        externalAttachmentsStack.axis = .vertical
        externalAttachmentsStack.spacing = 6
        stack.addArrangedSubview(externalAttachmentsStack)

        stack.addArrangedSubview(attachmentLabel(icon: "folder", text: "Internal"))
        stack.addArrangedSubview(uploadZone(icon: "folder", label: "Select from Path Vault", action: #selector(tappedVaultFile), tint: goldColor))

        vaultAttachmentsStack.axis = .vertical
        vaultAttachmentsStack.spacing = 6
        stack.addArrangedSubview(vaultAttachmentsStack)

        return card
    }

    private func uploadZone(icon: String, label: String, action: Selector, tint: UIColor? = nil) -> UIView {
        let isInternal = tint != nil
        let borderColor = isInternal ? goldColor : UIColor(white: 0.70, alpha: 1.0)
        let bgColor = isInternal ? goldColor.withAlphaComponent(0.06) : fieldBg

        let dashed = CAShapeLayer()
        dashed.strokeColor = borderColor.cgColor
        dashed.fillColor = UIColor.clear.cgColor
        dashed.lineDashPattern = [6, 4]
        dashed.lineWidth = 1.5

        let wrapper = UploadZoneView(dashed: dashed, borderColor: borderColor)
        wrapper.backgroundColor = bgColor
        wrapper.layer.cornerRadius = 8
        wrapper.layer.masksToBounds = true
        wrapper.heightAnchor.constraint(equalToConstant: 92).isActive = true

        let img = UIImageView(image: UIImage(systemName: icon))
        img.tintColor = tint ?? grayText
        img.contentMode = .scaleAspectFit
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 24).isActive = true
        img.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = isInternal ? goldColor : grayText
        lbl.translatesAutoresizingMaskIntoConstraints = false

        wrapper.addSubview(img)
        wrapper.addSubview(lbl)
        NSLayoutConstraint.activate([
            img.centerXAnchor.constraint(equalTo: wrapper.centerXAnchor),
            img.topAnchor.constraint(equalTo: wrapper.topAnchor, constant: 18),
            lbl.centerXAnchor.constraint(equalTo: wrapper.centerXAnchor),
            lbl.topAnchor.constraint(equalTo: img.bottomAnchor, constant: 8)
        ])

        let tap = UITapGestureRecognizer(target: self, action: action)
        wrapper.addGestureRecognizer(tap)
        wrapper.isUserInteractionEnabled = true
        return wrapper
    }

    private func addAttachmentRow(name: String, attachmentId: Int, isVault: Bool, size: Int? = nil) {
        let row = UIView()

        let icon = UIImageView(image: UIImage(systemName: "doc.fill"))
        icon.tintColor = tealColor
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 20).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let lbl = UILabel()
        lbl.text = name
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = darkText
        lbl.translatesAutoresizingMaskIntoConstraints = false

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

        let removeBtn = UIButton(type: .system)
        removeBtn.setImage(UIImage(systemName: "trash.fill"), for: .normal)
        removeBtn.tintColor = UIColor.systemRed
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.widthAnchor.constraint(equalToConstant: 22).isActive = true
        removeBtn.heightAnchor.constraint(equalToConstant: 22).isActive = true
        removeBtn.tag = attachmentId
        removeBtn.addTarget(self,
            action: isVault ? #selector(removeVaultAttachment(_:)) : #selector(removeExternalAttachment(_:)),
            for: .touchUpInside)

        row.addSubview(icon)
        row.addSubview(lbl)
        row.addSubview(sizeLbl)
        row.addSubview(removeBtn)
        NSLayoutConstraint.activate([
            row.heightAnchor.constraint(equalToConstant: 36),
            icon.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.trailingAnchor.constraint(equalTo: sizeLbl.leadingAnchor, constant: -6),
            sizeLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            sizeLbl.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -8),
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

        // Add user button row
        let addBtn = buildAddUserButton()
        addUserBtnWrapper = addBtn
        outerStack.addArrangedSubview(addBtn)

        // Grid for user avatars
        usersGridStack.axis = .vertical
        usersGridStack.spacing = 12
        outerStack.addArrangedSubview(usersGridStack)

        return card
    }

    private func buildAddUserButton() -> UIView {
        let wrapper = UIStackView()
        wrapper.axis = .horizontal
        wrapper.spacing = 10
        wrapper.alignment = .center
        wrapper.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedAddUser))
        wrapper.addGestureRecognizer(tap)

        // Gold dashed circle
        let circle = AddUserCircleView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.widthAnchor.constraint(equalToConstant: 48).isActive = true
        circle.heightAnchor.constraint(equalToConstant: 48).isActive = true

        let icon = UIImageView(image: UIImage(systemName: "plus"))
        icon.tintColor = goldColor
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: circle.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 20),
            icon.heightAnchor.constraint(equalToConstant: 20)
        ])

        let addLbl = UILabel()
        addLbl.text = "Add user"
        addLbl.font = UIFont.systemFont(ofSize: 13)
        addLbl.textColor = goldColor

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

    private func attachmentLabel(icon: String, text: String) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center

        let img = UIImageView(image: UIImage(systemName: icon))
        img.tintColor = tealColor
        img.contentMode = .scaleAspectFit
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 16).isActive = true
        img.heightAnchor.constraint(equalToConstant: 16).isActive = true

        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = tealColor

        stack.addArrangedSubview(img)
        stack.addArrangedSubview(lbl)
        return stack
    }

    private func fieldLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = tealColor
        return lbl
    }

    private func fieldInput(textField: UITextField, placeholder: String, icon: String? = nil) -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8
        container.layer.borderWidth = 1
        container.layer.borderColor = UIColor(white: 0.80, alpha: 1.0).cgColor
        container.heightAnchor.constraint(equalToConstant: 44).isActive = true

        textField.placeholder = placeholder
        textField.font = UIFont.systemFont(ofSize: 14)
        textField.textColor = darkText
        textField.backgroundColor = .clear
        textField.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(textField)

        if let iconName = icon {
            let img = UIImageView(image: UIImage(systemName: iconName))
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
        addQuestionPillView?.isHidden = !isVote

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
        guard let container = scopeContainerView, let path = scope.path?.name, !path.isEmpty else { return }

        container.subviews.forEach { $0.removeFromSuperview() }

        let row = makeScopeRow(
            pathName: path,
            trackName: scope.track?.name,
            destinationName: scope.destination?.name,
            targetType: scope.destination?.name != nil ? "destination" : (scope.track?.name != nil ? "track" : "path")
        )
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])

        container.isHidden = false
    }

    // MARK: - Form Editable State

    private func setFormEditable(_ editable: Bool) {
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
        btnProvider.isEnabled = editable

        // Event type radio
        eventTypeStack.isUserInteractionEnabled = editable
        eventTypeStack.alpha = alpha

        // Add user button
        addUserBtnWrapper?.isUserInteractionEnabled = editable
        addUserBtnWrapper?.alpha = alpha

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
            eventPathId = scope.path?.id
        }

        txtEventName.text = detail.title

        // Event type
        if let type = detail.eventType, ["Meeting", "Reminder", "Vote"].contains(type) {
            eventType = type
            updateEventTypeRadio()
            updateTypeVisibility()
        }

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
                btnProvider.setTitle(provider, for: .normal)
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
        if let startTime = detail.dueDate?.startTime, let d = timeFmt.date(from: startTime) {
            btnStartTime.setTitle(displayTimeFmt.string(from: d), for: .normal)
        }
        if let endTime = detail.dueDate?.endTime, let d = timeFmt.date(from: endTime) {
            btnEndTime.setTitle(displayTimeFmt.string(from: d), for: .normal)
        }
        isAllDay = detail.dueDate?.isAllDay ?? false
        switchAllDay.isOn = isAllDay
        btnStartTime.isHidden = isAllDay
        btnEndTime.isHidden = isAllDay

        // Repeat / Alert — store raw IDs; labels applied by applyRepeatAlertLabels
        if let repeatId = detail.repeatFrequency {
            selectedRepeatId = repeatId
        }
        if let alert1 = detail.alert1Minutes,
           let item = alertOptions.first(where: { $0.minutes == alert1 }) {
            selectedAlertId = item.id ?? ""
        }
        if let alert2 = detail.alert2Minutes,
           let item = alertOptions.first(where: { $0.minutes == alert2 }) {
            selectedSecondAlertId = item.id ?? ""
        }

        // Assigned Users
        for user in detail.assignedUsers ?? [] {
            if let uid = user.id, let name = user.name {
                assignedUsers.append((id: uid, name: name))
                addUserAvatar(name: name)
            }
        }

        // External Emails
        for email in detail.externalEmails ?? [] {
            externalEmails.append(email)
            addEmailChip(email)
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

        // Vote Schedule
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFmt2 = ISO8601DateFormatter()
        isoFmt2.formatOptions = [.withInternetDateTime]
        let displayScheduleFmt = DateFormatter()
        displayScheduleFmt.dateFormat = "dd/MM/yyyy"
        let displayScheduleTimeFmt = DateFormatter()
        displayScheduleTimeFmt.dateFormat = "h:mm a"

        func parseScheduleDate(_ str: String?) -> Date? {
            guard let s = str else { return nil }
            return isoFmt.date(from: s) ?? isoFmt2.date(from: s)
        }

        if let start = parseScheduleDate(detail.voteSchedule?.startsAt) {
            voteScheduleStart = start
            btnVoteStartDate.setTitle(displayScheduleFmt.string(from: start), for: .normal)
            btnVoteStartTime.setTitle(displayScheduleTimeFmt.string(from: start), for: .normal)
        }
        if let end = parseScheduleDate(detail.voteSchedule?.endsAt) {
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
        if let alert1 = detail.alert1Minutes,
           let item = alertOptions.first(where: { $0.minutes == alert1 }) {
            selectedAlertId = item.id ?? ""
            selectedAlert = item.name ?? ""
            btnAlert.setTitle(item.name, for: .normal)
        }
        if let alert2 = detail.alert2Minutes,
           let item = alertOptions.first(where: { $0.minutes == alert2 }) {
            selectedSecondAlertId = item.id ?? ""
            selectedSecondAlert = item.name ?? ""
            btnSecondAlert.setTitle(item.name, for: .normal)
        }
    }

    // MARK: - Actions

    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func tappedSave() {
        guard let name = txtEventName.text, !name.isEmpty else {
            showToast("Please enter an event name")
            return
        }

        // End date must not be before start date
        if let start = startDate, let end = endDate, end < start {
            showToast("End date cannot be before start date")
            return
        }

        // Vote: validate questions and options
        if eventType == "Vote" {
            for (i, q) in voteQuestions.enumerated() {
                if q.question.trimmingCharacters(in: .whitespaces).isEmpty {
                    showToast("Question \(i + 1) cannot be empty")
                    return
                }
                let filledOptions = q.options.filter { !$0.label.trimmingCharacters(in: .whitespaces).isEmpty }
                if filledOptions.count < 2 {
                    showToast("Question \(i + 1) must have at least 2 options")
                    return
                }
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
            if !isAllDay { strParams["start_time"] = timeFmt.string(from: start) }
        }
        if let end = endDate {
            strParams["end_date"] = fmt.string(from: end)
            if !isAllDay { strParams["end_time"] = timeFmt.string(from: end) }
        }

        strParams["is_all_day"] = isAllDay ? "1" : "0"
        if !selectedRepeatId.isEmpty { strParams["repeat"] = selectedRepeatId }
        if !selectedAlertId.isEmpty { strParams["alert_1"] = selectedAlertId }
        if !selectedSecondAlertId.isEmpty { strParams["alert_2"] = selectedSecondAlertId }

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
        if !colorTags.isEmpty {
            // Show API color tags
            let alert = UIAlertController(title: "Select Color", message: nil, preferredStyle: .actionSheet)
            for tag in colorTags {
                let title = tag.key ?? tag.hex ?? "Color"
                let action = UIAlertAction(title: title, style: .default) { [weak self] _ in
                    self?.selectedColorKey = tag.key
                    self?.selectedColorHex = tag.hex ?? "#4A93D2"
                    self?.viewColorDot.backgroundColor = self?.hexColor(tag.hex ?? "#4A93D2")
                }
                alert.addAction(action)
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            if let popover = alert.popoverPresentationController {
                popover.sourceView = viewColorDot
            }
            present(alert, animated: true)
        } else {
            // Fallback: hardcoded colors
            let colors = ["#E53935", "#D81B60", "#8E24AA", "#3949AB", "#1E88E5",
                          "#039BE5", "#00ACC1", "#00897B", "#43A047", "#7CB342",
                          "#F4511E", "#F6BF26", "#33B679", "#0B8043", "#616161"]
            let alert = UIAlertController(title: "Select Color", message: nil, preferredStyle: .actionSheet)
            colors.forEach { hex in
                let action = UIAlertAction(title: hex, style: .default) { [weak self] _ in
                    self?.selectedColorHex = hex
                    self?.viewColorDot.backgroundColor = self?.hexColor(hex)
                }
                alert.addAction(action)
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        }
    }

    @objc private func tappedProvider() {
        let options = ["Google Meet", "Zoom", "Teams", "Custom"]
        let alert = UIAlertController(title: "Meeting Provider", message: nil, preferredStyle: .actionSheet)
        options.forEach { option in
            alert.addAction(UIAlertAction(title: option, style: .default) { [weak self] _ in
                self?.meetingProvider = option
                self?.btnProvider.setTitle(option, for: .normal)
            })
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func allDayToggled() {
        isAllDay = switchAllDay.isOn
        btnStartTime.isHidden = isAllDay
        btnEndTime.isHidden = isAllDay
    }

    @objc private func tappedStartDate() { showDatePicker(for: .startDate) }
    @objc private func tappedStartTime() { showTimePicker(for: .startTime) }
    @objc private func tappedEndDate() { showDatePicker(for: .endDate) }
    @objc private func tappedEndTime() { showTimePicker(for: .endTime) }

    @objc private func tappedRepeat() {
        let alert = UIAlertController(title: "Repeat", message: nil, preferredStyle: .actionSheet)
        if !repeatOptions.isEmpty {
            for item in repeatOptions {
                alert.addAction(UIAlertAction(title: item.name ?? "", style: .default) { [weak self] _ in
                    self?.selectedRepeat = item.name ?? ""
                    self?.selectedRepeatId = item.id ?? ""
                    self?.btnRepeat.setTitle(item.name, for: .normal)
                })
            }
        } else {
            let fallback = [("Never", "never"), ("Daily", "daily"), ("Weekly", "weekly"), ("Monthly", "monthly"), ("Yearly", "yearly")]
            for (name, id) in fallback {
                alert.addAction(UIAlertAction(title: name, style: .default) { [weak self] _ in
                    self?.selectedRepeat = name
                    self?.selectedRepeatId = id
                    self?.btnRepeat.setTitle(name, for: .normal)
                })
            }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func tappedAlert() { showAlertPicker(isSecond: false) }
    @objc private func tappedSecondAlert() { showAlertPicker(isSecond: true) }

    private func showAlertPicker(isSecond: Bool) {
        let alert = UIAlertController(title: isSecond ? "Second Alert" : "Alert", message: nil, preferredStyle: .actionSheet)
        if !alertOptions.isEmpty {
            for item in alertOptions {
                alert.addAction(UIAlertAction(title: item.name ?? "", style: .default) { [weak self] _ in
                    if isSecond {
                        self?.selectedSecondAlert = item.name ?? ""
                        self?.selectedSecondAlertId = item.id ?? ""
                        self?.btnSecondAlert.setTitle(item.name, for: .normal)
                    } else {
                        self?.selectedAlert = item.name ?? ""
                        self?.selectedAlertId = item.id ?? ""
                        self?.btnAlert.setTitle(item.name, for: .normal)
                    }
                })
            }
        } else {
            let fallback = [("None", "none"), ("5 min before", "5"), ("10 min before", "10"),
                            ("30 min before", "30"), ("1 hour before", "60"), ("1 day before", "1440")]
            for (name, id) in fallback {
                alert.addAction(UIAlertAction(title: name, style: .default) { [weak self] _ in
                    if isSecond {
                        self?.selectedSecondAlert = name
                        self?.selectedSecondAlertId = id
                        self?.btnSecondAlert.setTitle(name, for: .normal)
                    } else {
                        self?.selectedAlert = name
                        self?.selectedAlertId = id
                        self?.btnAlert.setTitle(name, for: .normal)
                    }
                })
            }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func tappedAddEmail() {
        guard let email = txtExternalEmail.text, !email.isEmpty, email.contains("@") else {
            showToast("Enter a valid email address")
            return
        }
        guard !externalEmails.contains(email) else { return }
        externalEmails.append(email)
        txtExternalEmail.text = ""
        addEmailChip(email)
    }

    @objc private func tappedExternalFile() {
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

    // Adds a row for a locally-picked file (not yet on server). Tag identifies it in selectedExternalFiles.
    private func addLocalFileRow(name: String, tag: Int) {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 36).isActive = true

        let icon = UIImageView(image: UIImage(systemName: "doc.fill"))
        icon.tintColor = tealColor
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 18).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 18).isActive = true

        let nameLbl = UILabel()
        nameLbl.text = name
        nameLbl.font = UIFont.systemFont(ofSize: 13)
        nameLbl.textColor = darkText
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        let removeBtn = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            removeBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        } else {
            removeBtn.setTitle("✕", for: .normal)
        }
        removeBtn.tintColor = .systemRed
        removeBtn.tag = tag
        removeBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBtn.addTarget(self, action: #selector(removeLocalExternalFile(_:)), for: .touchUpInside)

        row.addSubview(icon)
        row.addSubview(nameLbl)
        row.addSubview(removeBtn)
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            removeBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            removeBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            removeBtn.widthAnchor.constraint(equalToConstant: 28),
            removeBtn.heightAnchor.constraint(equalToConstant: 28),
            nameLbl.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            nameLbl.trailingAnchor.constraint(equalTo: removeBtn.leadingAnchor, constant: -6),
            nameLbl.centerYAnchor.constraint(equalTo: row.centerYAnchor)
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
    }

    @objc private func tappedAddUser() {
        let vc = AddUserBottomSheetVC()
        vc.preSelectedUserIds = assignedUsers.map { $0.id }
        vc.onUsersSelected = { [weak self] users in
            guard let self = self else { return }
            users.forEach { user in
                guard let uid = user.userId else { return }
                if !self.assignedUsers.contains(where: { $0.id == uid }) {
                    self.assignedUsers.append((id: uid, name: user.name ?? ""))
                    self.addUserAvatar(name: user.name ?? "?")
                }
            }
        }
        present(vc, animated: true)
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
        picker.date = (target == .startTime ? startDate : endDate) ?? Date()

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
                self.btnStartTime.setTitle(fmt.string(from: picker.date), for: .normal)
                if self.startDate == nil { self.startDate = picker.date }
            } else {
                self.btnEndTime.setTitle(fmt.string(from: picker.date), for: .normal)
                if self.endDate == nil { self.endDate = picker.date }
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - Email Chips

    private func addEmailChip(_ email: String) {
        let chip = UIView()
        chip.backgroundColor = tealColor.withAlphaComponent(0.15)
        chip.layer.cornerRadius = 12
        chip.layer.borderWidth = 1
        chip.layer.borderColor = tealColor.withAlphaComponent(0.3).cgColor

        let envIcon = UIImageView(image: UIImage(systemName: "envelope.fill"))
        envIcon.tintColor = tealColor
        envIcon.contentMode = .scaleAspectFit
        envIcon.translatesAutoresizingMaskIntoConstraints = false
        envIcon.widthAnchor.constraint(equalToConstant: 12).isActive = true
        envIcon.heightAnchor.constraint(equalToConstant: 12).isActive = true

        let lbl = UILabel()
        lbl.text = email
        lbl.font = UIFont.systemFont(ofSize: 12)
        lbl.textColor = tealColor
        lbl.translatesAutoresizingMaskIntoConstraints = false

        let xBtn = UIButton(type: .system)
        xBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        xBtn.tintColor = tealColor
        xBtn.translatesAutoresizingMaskIntoConstraints = false
        xBtn.widthAnchor.constraint(equalToConstant: 16).isActive = true
        xBtn.heightAnchor.constraint(equalToConstant: 16).isActive = true

        chip.addSubview(envIcon)
        chip.addSubview(lbl)
        chip.addSubview(xBtn)
        NSLayoutConstraint.activate([
            envIcon.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 8),
            envIcon.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            lbl.leadingAnchor.constraint(equalTo: envIcon.trailingAnchor, constant: 4),
            lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            xBtn.leadingAnchor.constraint(equalTo: lbl.trailingAnchor, constant: 4),
            xBtn.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -8),
            xBtn.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            chip.heightAnchor.constraint(equalToConstant: 28)
        ])

        xBtn.tag = externalEmails.firstIndex(of: email) ?? 0
        xBtn.addTarget(self, action: #selector(removeEmailChip(_:)), for: .touchUpInside)
        emailChipsStack.addArrangedSubview(chip)
    }

    @objc private func removeEmailChip(_ sender: UIButton) {
        let idx = sender.tag
        guard idx < externalEmails.count else { return }
        externalEmails.remove(at: idx)
        if let superview = sender.superview {
            emailChipsStack.removeArrangedSubview(superview)
            superview.removeFromSuperview()
        }
    }

    // MARK: - User Avatars

    private func addUserAvatar(name: String) {
        let initials = name.split(separator: " ").compactMap { $0.first.map { String($0) } }.prefix(2).joined()

        // Each user is a vertical column: avatar circle + name
        let col = UIStackView()
        col.axis = .vertical
        col.spacing = 4
        col.alignment = .center

        let circle = UIView()
        circle.backgroundColor = tealColor
        circle.layer.cornerRadius = 28
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.widthAnchor.constraint(equalToConstant: 56).isActive = true
        circle.heightAnchor.constraint(equalToConstant: 56).isActive = true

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

        let nameLbl = UILabel()
        nameLbl.text = name.components(separatedBy: " ").first ?? name
        nameLbl.font = UIFont.systemFont(ofSize: 11)
        nameLbl.textColor = darkText
        nameLbl.textAlignment = .center
        nameLbl.numberOfLines = 1

        col.addArrangedSubview(circle)
        col.addArrangedSubview(nameLbl)

        // Add to grid: 4 items per row
        let colsPerRow = 4
        let lastRow = usersGridStack.arrangedSubviews.last as? UIStackView
        if let row = lastRow, row.arrangedSubviews.count < colsPerRow {
            row.addArrangedSubview(col)
        } else {
            let newRow = UIStackView()
            newRow.axis = .horizontal
            newRow.spacing = 12
            newRow.distribution = .fillEqually
            newRow.addArrangedSubview(col)
            usersGridStack.addArrangedSubview(newRow)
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
        let tag = nextLocalFileTag; nextLocalFileTag += 1
        let file = MultipartFile(key: "external_attachments[]", fileName: fileName, data: data, mimeType: url.mimeType)
        selectedExternalFiles.append((tag: tag, file: file))
        DispatchQueue.main.async { self.addLocalFileRow(name: fileName, tag: tag) }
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
