//
//  CreateEventVC.swift
//  Gate Global
//

import UIKit

enum CreateEventMode {
    case create(targetType: String?, targetId: Int?, pathName: String?, trackName: String?, destinationName: String?)
    case detail(eventId: Int)
}

class CreateEventVC: UIViewController {

    // MARK: - Colors / Style helpers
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
    private var eventType: String = "Meeting"       // Meeting | Reminder | Vote
    private var selectedColorHex: String = "#4A93D2"
    private var meetingProvider: String = "Custom"  // Google Meet | Zoom | Teams | Custom
    private var isAllDay: Bool = false
    private var startDate: Date?
    private var endDate: Date?
    private var selectedRepeat: String = "Never"
    private var selectedAlert: String = "None"
    private var selectedSecondAlert: String = "None"
    private var externalEmails: [String] = []
    private var assignedUsers: [(id: Int, name: String)] = []

    // MARK: - Header
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblTitle = UILabel()
    private let btnSave = UIButton(type: .system)

    // MARK: - Scroll
    private let scrollView = UIScrollView()
    private let scrollContent = UIView()

    // MARK: - Scope
    private let scopeChipRow = UIView()

    // MARK: - Event Type
    private let segEventType = UISegmentedControl(items: ["Meeting", "Reminder", "Vote"])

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

    // MARK: - Due Date
    private let btnStartDate = UIButton(type: .system)
    private let btnStartTime = UIButton(type: .system)
    private let btnEndDate = UIButton(type: .system)
    private let btnEndTime = UIButton(type: .system)
    private let switchAllDay = UISwitch()
    private let btnRepeat = UIButton(type: .system)

    // MARK: - Alerts
    private let btnAlert = UIButton(type: .system)
    private let btnSecondAlert = UIButton(type: .system)

    // MARK: - External Emails
    private let txtExternalEmail = UITextField()
    private let emailChipsStack = UIStackView()

    // MARK: - Assign Users
    private let usersScrollView = UIScrollView()
    private let usersStack = UIStackView()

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
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: - Build UI
    private func buildUI() {
        buildHeader()
        buildScroll()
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

        lblTitle.text = "Create Event"
        lblTitle.textColor = .white
        lblTitle.font = UIFont.boldSystemFont(ofSize: 17)
        lblTitle.textAlignment = .center

        btnSave.setTitle("Save", for: .normal)
        btnSave.setTitleColor(goldColor, for: .normal)
        btnSave.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
        btnSave.addTarget(self, action: #selector(tappedSave), for: .touchUpInside)

        [btnBack, lblTitle, btnSave].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            btnBack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),
            btnBack.widthAnchor.constraint(equalToConstant: 32),
            btnBack.heightAnchor.constraint(equalToConstant: 32),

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

        // Scope chips (if applicable)
        if let scopeView = buildScopeView() {
            mainStack.addArrangedSubview(scopeView)
            mainStack.setCustomSpacing(12, after: scopeView)
        }

        // EVENT DETAILS section
        mainStack.addArrangedSubview(sectionHeader("EVENT DETAILS"))
        let detailsCard = buildDetailsCard()
        mainStack.addArrangedSubview(detailsCard)
        mainStack.setCustomSpacing(16, after: detailsCard)

        // ATTACHMENT section
        mainStack.addArrangedSubview(sectionHeader("ATTACHMENT"))
        let attachCard = buildAttachmentCard()
        mainStack.addArrangedSubview(attachCard)
        mainStack.setCustomSpacing(16, after: attachCard)

        // ASSIGN USER section
        mainStack.addArrangedSubview(sectionHeader("ASSIGN USER"))
        let usersCard = buildUsersCard()
        mainStack.addArrangedSubview(usersCard)
    }

    // MARK: - Scope View
    private func buildScopeView() -> UIView? {
        guard case .create(let targetType, _, let pathName, let trackName, let destinationName) = mode else { return nil }
        guard let pathName = pathName, !pathName.isEmpty else { return nil }

        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8
        container.layer.masksToBounds = true

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 4
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -12)
        ])

        let forLabel = UILabel()
        forLabel.text = "EVENT FOR"
        forLabel.font = UIFont.boldSystemFont(ofSize: 11)
        forLabel.textColor = grayText
        stack.addArrangedSubview(forLabel)

        func chip(_ text: String, color: UIColor) -> UIView {
            let lbl = UILabel()
            lbl.text = text
            lbl.font = UIFont.systemFont(ofSize: 12)
            lbl.textColor = .white
            lbl.backgroundColor = color
            lbl.layer.cornerRadius = 10
            lbl.layer.masksToBounds = true
            lbl.textAlignment = .center
            lbl.setContentHuggingPriority(.required, for: .horizontal)
            lbl.translatesAutoresizingMaskIntoConstraints = false
            let wrapper = UIView()
            wrapper.addSubview(lbl)
            NSLayoutConstraint.activate([
                lbl.topAnchor.constraint(equalTo: wrapper.topAnchor),
                lbl.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
                lbl.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 8),
                lbl.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -8)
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

        stack.addArrangedSubview(chip(pathName, color: tealColor))

        if let track = trackName, !track.isEmpty, targetType != "path" {
            stack.addArrangedSubview(arrow())
            stack.addArrangedSubview(chip(track, color: UIColor(red: 0.42, green: 0.60, blue: 0.47, alpha: 1.0)))
        }

        if let dest = destinationName, !dest.isEmpty, targetType == "destination" {
            stack.addArrangedSubview(arrow())
            stack.addArrangedSubview(chip(dest, color: UIColor(red: 0.75, green: 0.47, blue: 0.26, alpha: 1.0)))
        }

        return container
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

        // Event Type
        stack.addArrangedSubview(fieldLabel("Event Type"))
        segEventType.selectedSegmentIndex = 0
        segEventType.addTarget(self, action: #selector(eventTypeChanged), for: .valueChanged)
        stack.addArrangedSubview(segEventType)

        // Event Name + Color
        stack.addArrangedSubview(fieldLabel("Event Name"))
        let nameRow = buildNameRow()
        stack.addArrangedSubview(nameRow)

        // Meeting fields
        stack.addArrangedSubview(meetingFieldsCard)
        buildMeetingFields()

        // Vote Description
        stack.addArrangedSubview(voteDescCard)
        buildVoteDesc()
        voteDescCard.isHidden = true

        // Due Date
        stack.addArrangedSubview(fieldLabel("Due Date"))
        stack.addArrangedSubview(buildDueDateCard())

        // Alerts row
        let alertsRow = buildAlertsRow()
        stack.addArrangedSubview(alertsRow)

        // External Users
        stack.addArrangedSubview(fieldLabel("External Users"))
        stack.addArrangedSubview(buildExternalUsersSection())

        return card
    }

    private func buildNameRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8

        txtEventName.placeholder = "Enter event name"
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

        stack.addArrangedSubview(fieldLabel("Meeting Link"))
        stack.addArrangedSubview(buildMeetingLinkRow())
        stack.addArrangedSubview(fieldLabel("Location"))
        stack.addArrangedSubview(fieldInput(textField: txtLocation, placeholder: "Enter location", icon: "mappin"))
    }

    private func buildMeetingLinkRow() -> UIView {
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8

        txtMeetingLink.placeholder = "Enter meeting link"
        txtMeetingLink.font = UIFont.systemFont(ofSize: 14)
        txtMeetingLink.textColor = darkText
        txtMeetingLink.backgroundColor = .clear
        txtMeetingLink.keyboardType = .URL
        txtMeetingLink.autocapitalizationType = .none
        txtMeetingLink.translatesAutoresizingMaskIntoConstraints = false

        btnProvider.setTitle("Custom ▾", for: .normal)
        btnProvider.setTitleColor(grayText, for: .normal)
        btnProvider.titleLabel?.font = UIFont.systemFont(ofSize: 12)
        btnProvider.backgroundColor = UIColor(white: 0.88, alpha: 1.0)
        btnProvider.layer.cornerRadius = 6
        btnProvider.contentEdgeInsets = UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)
        btnProvider.translatesAutoresizingMaskIntoConstraints = false
        btnProvider.addTarget(self, action: #selector(tappedProvider), for: .touchUpInside)

        container.addSubview(txtMeetingLink)
        container.addSubview(btnProvider)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            txtMeetingLink.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            txtMeetingLink.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            txtMeetingLink.trailingAnchor.constraint(equalTo: btnProvider.leadingAnchor, constant: -8),
            btnProvider.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            btnProvider.centerYAnchor.constraint(equalTo: container.centerYAnchor)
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

        // All Day row
        let allDayRow = UIView()
        allDayRow.heightAnchor.constraint(equalToConstant: 48).isActive = true
        let allDayLabel = UILabel()
        allDayLabel.text = "All Day"
        allDayLabel.font = UIFont.systemFont(ofSize: 13)
        allDayLabel.textColor = grayText
        allDayLabel.translatesAutoresizingMaskIntoConstraints = false
        switchAllDay.translatesAutoresizingMaskIntoConstraints = false
        switchAllDay.onTintColor = tealColor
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

        // Starts row
        let startsRow = buildDateTimeRow(label: "Starts", dateBtn: btnStartDate, timeBtn: btnStartTime)
        btnStartDate.setTitle("Select", for: .normal)
        btnStartDate.addTarget(self, action: #selector(tappedStartDate), for: .touchUpInside)
        btnStartTime.setTitle("", for: .normal)
        btnStartTime.addTarget(self, action: #selector(tappedStartTime), for: .touchUpInside)
        stack.addArrangedSubview(startsRow)
        stack.addArrangedSubview(divider())

        // Ends row
        let endsRow = buildDateTimeRow(label: "Ends", dateBtn: btnEndDate, timeBtn: btnEndTime)
        btnEndDate.setTitle("Select", for: .normal)
        btnEndDate.addTarget(self, action: #selector(tappedEndDate), for: .touchUpInside)
        btnEndTime.setTitle("", for: .normal)
        btnEndTime.addTarget(self, action: #selector(tappedEndTime), for: .touchUpInside)
        stack.addArrangedSubview(endsRow)
        stack.addArrangedSubview(divider())

        // Repeat row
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
        lbl.widthAnchor.constraint(equalToConstant: 64).isActive = true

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
        lbl.widthAnchor.constraint(equalToConstant: 64).isActive = true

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

        func alertColumn(label: String, btn: UIButton, default text: String) -> UIView {
            let col = UIStackView()
            col.axis = .vertical
            col.spacing = 6
            col.addArrangedSubview(fieldLabel(label))
            stylePickerButton(btn)
            btn.setTitle(text, for: .normal)
            let container = UIView()
            container.backgroundColor = fieldBg
            container.layer.cornerRadius = 8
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

        row.addArrangedSubview(alertColumn(label: "Alert", btn: btnAlert, default: "None"))
        row.addArrangedSubview(alertColumn(label: "2nd Alert", btn: btnSecondAlert, default: "None"))
        return row
    }

    private func buildExternalUsersSection() -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8

        // Input row
        let inputRow = UIView()
        let container = UIView()
        container.backgroundColor = fieldBg
        container.layer.cornerRadius = 8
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

        // Email chips
        emailChipsStack.axis = .horizontal
        emailChipsStack.spacing = 6
        emailChipsStack.alignment = .center
        emailChipsStack.flexibleTrailingSubview()
        stack.addArrangedSubview(emailChipsStack)

        return stack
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

        let extLabel = fieldLabel("External (Upload File)")
        stack.addArrangedSubview(extLabel)
        stack.addArrangedSubview(uploadZone(icon: "icloud.and.arrow.up", label: "Select file to upload", action: #selector(tappedExternalFile)))

        let intLabel = fieldLabel("Internal (Path Vault)")
        stack.addArrangedSubview(intLabel)
        stack.addArrangedSubview(uploadZone(icon: "folder", label: "Select from Path Vault", action: #selector(tappedVaultFile), tint: goldColor))

        return card
    }

    private func uploadZone(icon: String, label: String, action: Selector, tint: UIColor? = nil) -> UIView {
        let zone = UIView()
        zone.backgroundColor = fieldBg
        zone.layer.cornerRadius = 8
        zone.layer.borderWidth = 1
        zone.layer.borderColor = UIColor(white: 0.85, alpha: 1.0).cgColor
        zone.heightAnchor.constraint(equalToConstant: 92).isActive = true

        let img = UIImageView(image: UIImage(systemName: icon))
        img.tintColor = tint ?? grayText
        img.contentMode = .scaleAspectFit
        img.translatesAutoresizingMaskIntoConstraints = false
        img.widthAnchor.constraint(equalToConstant: 24).isActive = true
        img.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = grayText
        lbl.translatesAutoresizingMaskIntoConstraints = false

        zone.addSubview(img)
        zone.addSubview(lbl)
        NSLayoutConstraint.activate([
            img.centerXAnchor.constraint(equalTo: zone.centerXAnchor),
            img.topAnchor.constraint(equalTo: zone.topAnchor, constant: 18),
            lbl.centerXAnchor.constraint(equalTo: zone.centerXAnchor),
            lbl.topAnchor.constraint(equalTo: img.bottomAnchor, constant: 8)
        ])

        let tap = UITapGestureRecognizer(target: self, action: action)
        zone.addGestureRecognizer(tap)
        zone.isUserInteractionEnabled = true
        return zone
    }

    // MARK: - Users Card
    private func buildUsersCard() -> UIView {
        let card = UIView()
        card.backgroundColor = cardBg
        card.layer.cornerRadius = 8
        card.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]

        let addBtn = buildAddUserButton()
        addBtn.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(addBtn)

        usersScrollView.showsHorizontalScrollIndicator = false
        usersScrollView.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(usersScrollView)

        usersStack.axis = .horizontal
        usersStack.spacing = 10
        usersStack.alignment = .center
        usersStack.translatesAutoresizingMaskIntoConstraints = false
        usersScrollView.addSubview(usersStack)

        NSLayoutConstraint.activate([
            addBtn.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            addBtn.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            addBtn.widthAnchor.constraint(equalToConstant: 48),
            addBtn.heightAnchor.constraint(equalToConstant: 48),

            usersScrollView.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            usersScrollView.leadingAnchor.constraint(equalTo: addBtn.trailingAnchor, constant: 10),
            usersScrollView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            usersScrollView.heightAnchor.constraint(equalToConstant: 48),
            usersScrollView.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),

            usersStack.topAnchor.constraint(equalTo: usersScrollView.topAnchor),
            usersStack.leadingAnchor.constraint(equalTo: usersScrollView.leadingAnchor),
            usersStack.trailingAnchor.constraint(equalTo: usersScrollView.trailingAnchor),
            usersStack.bottomAnchor.constraint(equalTo: usersScrollView.bottomAnchor),
            usersStack.heightAnchor.constraint(equalTo: usersScrollView.heightAnchor)
        ])
        return card
    }

    private func buildAddUserButton() -> UIView {
        let btn = UIView()
        btn.backgroundColor = UIColor(white: 0.90, alpha: 1.0)
        btn.layer.cornerRadius = 24
        btn.layer.borderWidth = 1.5
        btn.layer.borderColor = tealColor.cgColor

        let icon = UIImageView(image: UIImage(systemName: "plus"))
        icon.tintColor = tealColor
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        btn.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: btn.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 20),
            icon.heightAnchor.constraint(equalToConstant: 20)
        ])
        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedAddUser))
        btn.addGestureRecognizer(tap)
        btn.isUserInteractionEnabled = true
        return btn
    }

    // MARK: - Helpers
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

    // MARK: - ViewModel Binding
    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message.isEmpty ? "Event created successfully." : message)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    self?.navigationController?.popViewController(animated: true)
                }
            }
        }
        viewModel.onError = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message)
            }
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

        var params: [String: Any] = [
            "title": name,
            "event_type": eventType,
            "color": selectedColorHex
        ]

        if eventType == "Meeting" {
            if let link = txtMeetingLink.text, !link.isEmpty {
                params["meeting_link"] = link
                params["meeting_provider"] = meetingProvider
            }
            if let location = txtLocation.text, !location.isEmpty {
                params["location"] = location
            }
        }

        if eventType == "Vote", let desc = tvDescription.text, !desc.isEmpty {
            params["description"] = desc
        }

        if let start = startDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            params["start_date"] = formatter.string(from: start)
            if !isAllDay {
                formatter.dateFormat = "HH:mm"
                params["start_time"] = formatter.string(from: start)
            }
        }

        if let end = endDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            params["end_date"] = formatter.string(from: end)
            if !isAllDay {
                formatter.dateFormat = "HH:mm"
                params["end_time"] = formatter.string(from: end)
            }
        }

        params["is_all_day"] = isAllDay
        params["repeat"] = selectedRepeat
        params["alert"] = selectedAlert

        if !externalEmails.isEmpty {
            params["external_emails"] = externalEmails
        }

        if !assignedUsers.isEmpty {
            params["user_ids"] = assignedUsers.map { $0.id }
        }

        if case .create(let targetType, let targetId, _, _, _) = mode {
            if let type = targetType { params["target_type"] = type }
            if let id = targetId { params["target_id"] = id }
        }

        viewModel.createEvent(params: params)
    }

    @objc private func eventTypeChanged() {
        let types = ["Meeting", "Reminder", "Vote"]
        eventType = types[segEventType.selectedSegmentIndex]
        meetingFieldsCard.isHidden = eventType != "Meeting"
        voteDescCard.isHidden = eventType != "Vote"
    }

    @objc private func tappedColorPicker() {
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

    @objc private func tappedProvider() {
        let options = ["Google Meet", "Zoom", "Teams", "Custom"]
        let alert = UIAlertController(title: "Meeting Provider", message: nil, preferredStyle: .actionSheet)
        options.forEach { option in
            let action = UIAlertAction(title: option, style: .default) { [weak self] _ in
                self?.meetingProvider = option
                self?.btnProvider.setTitle("\(option) ▾", for: .normal)
            }
            alert.addAction(action)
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
        let options = ["Never", "Daily", "Weekly", "Monthly", "Yearly"]
        let alert = UIAlertController(title: "Repeat", message: nil, preferredStyle: .actionSheet)
        options.forEach { opt in
            let action = UIAlertAction(title: opt, style: .default) { [weak self] _ in
                self?.selectedRepeat = opt
                self?.btnRepeat.setTitle(opt, for: .normal)
            }
            alert.addAction(action)
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func tappedAlert() { showAlertPicker(isSecond: false) }
    @objc private func tappedSecondAlert() { showAlertPicker(isSecond: true) }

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
        showToast("File picker coming soon")
    }

    @objc private func tappedVaultFile() {
        showToast("Vault picker coming soon")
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

    // MARK: - Date / Time Pickers
    private enum DatePickerTarget { case startDate, startTime, endDate, endTime }

    private func showDatePicker(for target: DatePickerTarget) {
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        if #available(iOS 13.4, *) { picker.preferredDatePickerStyle = .wheels }
        picker.date = (target == .startDate ? startDate : endDate) ?? Date()

        let alert = UIAlertController(title: target == .startDate ? "Start Date" : "End Date", message: "\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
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
            fmt.dateFormat = "MMM d, yyyy"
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

        let alert = UIAlertController(title: target == .startTime ? "Start Time" : "End Time", message: "\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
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
            } else {
                self.btnEndTime.setTitle(fmt.string(from: picker.date), for: .normal)
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func showAlertPicker(isSecond: Bool) {
        let options = ["None", "5 minutes before", "10 minutes before", "30 minutes before",
                       "1 hour before", "1 day before", "1 week before"]
        let alert = UIAlertController(title: isSecond ? "2nd Alert" : "Alert", message: nil, preferredStyle: .actionSheet)
        options.forEach { opt in
            let action = UIAlertAction(title: opt, style: .default) { [weak self] _ in
                guard let self = self else { return }
                if isSecond {
                    self.selectedSecondAlert = opt
                    self.btnSecondAlert.setTitle(opt, for: .normal)
                } else {
                    self.selectedAlert = opt
                    self.btnAlert.setTitle(opt, for: .normal)
                }
            }
            alert.addAction(action)
        }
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

        chip.addSubview(lbl)
        chip.addSubview(xBtn)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 8),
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
        let circle = UIView()
        circle.backgroundColor = tealColor
        circle.layer.cornerRadius = 20
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.widthAnchor.constraint(equalToConstant: 40).isActive = true
        circle.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let lbl = UILabel()
        lbl.text = initials.uppercased()
        lbl.font = UIFont.boldSystemFont(ofSize: 13)
        lbl.textColor = .white
        lbl.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(lbl)
        NSLayoutConstraint.activate([
            lbl.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            lbl.centerYAnchor.constraint(equalTo: circle.centerYAnchor)
        ])
        usersStack.addArrangedSubview(circle)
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

        UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut) {
            toast.alpha = 0
        } completion: { _ in
            toast.removeFromSuperview()
        }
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

// MARK: - UIStackView helper
private extension UIStackView {
    func flexibleTrailingSubview() {
        // No-op — just a placeholder to allow wrapping chips horizontally via scroll
    }
}
