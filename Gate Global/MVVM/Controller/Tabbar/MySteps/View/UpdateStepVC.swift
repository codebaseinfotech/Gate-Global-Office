//
//  UpdateStepVC.swift
//  Gate Global
//

import UIKit

enum UpdateStepMode {
    case update(step: StepItem)
    case createSubStep(parent: StepItem)
    case create(targetType: String, targetId: Int, targetName: String)
}

class UpdateStepVC: UIViewController {  

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }

    // MARK: - Mode & ViewModel
    private let mode: UpdateStepMode
    private let viewModel = UpdateStepVM()

    // MARK: - Form State
    private var selectedStatusApi: String
    private var selectedRepeatApi: String = "never"
    private var selectedAlertMinutes: Int? = nil
    private var selectedSecondAlertMinutes: Int? = nil
    private var repeats: [RepeatItem] = []
    private var alerts: [AlertItem] = []
    private var selectedDate: Date?
    private var selectedUsers: [MemberUser] = []
    private var calendarEnabled: Bool = true
    private var isDescPlaceholder: Bool = true
    private var pendingDeleteSubStepId: Int?
    private var subStepRowViews: [Int: UIView] = [:]
    private var subStepsBodyStack: UIStackView?

    // MARK: - Header UI
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblTitle = UILabel()
    private let btnAction = UIButton(type: .system)

    // MARK: - Scroll
    private let scrollView = UIScrollView()
    private let scrollContent = UIView()

    // MARK: - Form Fields
    private let lblStepFor = UILabel()
    private let txtStepName = UITextField()
    private let tvDescription = UITextView()
    private let btnDueDate = UIButton(type: .system)
    private let btnStatus = UIButton(type: .system)
    private let txtHashtag = UITextField()
    private var hashtags: [String] = []
    private weak var hashtagChipsStack: UIStackView?
    private let btnRepeat = UIButton(type: .system)
    private let btnAlert = UIButton(type: .system)
    private let btnSecondAlert = UIButton(type: .system)
    private let switchCalendar = UISwitch()
    private let btnCreateSubStep = UIButton(type: .system)

    // MARK: - User UI
    private let usersScrollView = UIScrollView()
    private let usersStack = UIStackView()

    // MARK: - Attachment UI
    private var externalFilesStack: UIStackView!
    private var internalFilesStack: UIStackView!

    // MARK: - Attachment State
    private var selectedExternalFiles: [MultipartFile] = []
    private var selectedInternalFiles: [VaultFileSelection] = []

    // MARK: - DropDowns
    private let statusDropDown = DropDown()
    private let repeatDropDown = DropDown()
    private let alertDropDown = DropDown()
    private let secondAlertDropDown = DropDown()

    // MARK: - Init
    init(mode: UpdateStepMode) {
        self.mode = mode
        switch mode {
        case .update(let step): self.selectedStatusApi = step.status ?? "pending"
        case .createSubStep, .create: self.selectedStatusApi = "pending"
        }
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = screenBg
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupHeader()
        setupScrollView()
        setupDropDowns()
        bindViewModel()
        populateForm()
        viewModel.fetchLookups()
    }

    // MARK: - Header
    private func setupHeader() {
        headerView.backgroundColor = tealColor
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 52)
        ])

        let darkGold = UIColor(red: 0.373, green: 0.325, blue: 0.129, alpha: 1)
        btnBack.setTitle("< Back", for: .normal)
        btnBack.setTitleColor(darkGold, for: .normal)
        btnBack.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        btnBack.backgroundColor = goldColor
        btnBack.layer.cornerRadius = 15
        btnBack.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        btnBack.addTarget(self, action: #selector(tappedBack), for: .touchUpInside)

        switch mode {
        case .update(let step):
            lblTitle.text = step.parentId != nil ? "Update Sub Step" : "Update Step"
            btnAction.setTitle(step.parentId != nil ? "Update Sub Step +" : "Update Step +", for: .normal)
        case .createSubStep:
            lblTitle.text = "Create Sub Step"
            btnAction.setTitle("Create Sub Step +", for: .normal)
        case .create:
            lblTitle.text = "Create Step"
            btnAction.setTitle("Create Step +", for: .normal)
        }

        lblTitle.font = .systemFont(ofSize: 16, weight: .semibold)
        lblTitle.textColor = .white

        btnAction.setTitleColor(darkGold, for: .normal)
        btnAction.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        btnAction.backgroundColor = goldColor
        btnAction.layer.cornerRadius = 15
        btnAction.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        btnAction.addTarget(self, action: #selector(tappedAction), for: .touchUpInside)

        [btnBack, lblTitle, btnAction].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            headerView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            btnBack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -12),
            btnBack.heightAnchor.constraint(equalToConstant: 30),

            lblTitle.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            lblTitle.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),

            btnAction.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            btnAction.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -10),
            btnAction.heightAnchor.constraint(equalToConstant: 30)
        ])
    }

    // MARK: - Scroll View
    private func setupScrollView() {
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

        let myStepCard = buildMyStepCard()
        let attachmentCard = buildAttachmentCard()
        let userCard = buildUserCard()

        // Build sub-steps card only in update mode when substeps exist
        var subStepsCard: UIView? = nil
        if case .update(let step) = mode, let subs = step.substeps, !subs.isEmpty {
            subStepsCard = buildSubStepsCard(substeps: subs)
        }

        var previousAnchor = scrollContent.topAnchor
        func pinCard(_ cardView: UIView, topConstant: CGFloat = 14) {
            cardView.translatesAutoresizingMaskIntoConstraints = false
            scrollContent.addSubview(cardView)
            NSLayoutConstraint.activate([
                cardView.topAnchor.constraint(equalTo: previousAnchor, constant: topConstant),
                cardView.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: 12),
                cardView.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -12)
            ])
            previousAnchor = cardView.bottomAnchor
        }

        pinCard(myStepCard)
        if let subStepsCard = subStepsCard { pinCard(subStepsCard) }
        pinCard(attachmentCard)
        pinCard(userCard)

        userCard.bottomAnchor.constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -100).isActive = true
        previousAnchor.constraint(equalTo: scrollContent.bottomAnchor, constant: -32).isActive = true
    }

    // MARK: - Section Card Builder
    private func buildSectionCard(title: String) -> (container: UIView, body: UIView) {
        let container = UIView()
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.08
        container.layer.shadowRadius = 4
        container.layer.shadowOffset = CGSize(width: 0, height: 2)

        let headerBar = UIView()
        headerBar.backgroundColor = tealColor
        headerBar.layer.cornerRadius = 8
        headerBar.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        headerBar.translatesAutoresizingMaskIntoConstraints = false

        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = .systemFont(ofSize: 14, weight: .semibold)
        titleLbl.textColor = .white
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        headerBar.addSubview(titleLbl)

        let body = UIView()
        body.backgroundColor = .white
        body.layer.cornerRadius = 8
        body.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        body.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(headerBar)
        container.addSubview(body)

        NSLayoutConstraint.activate([
            titleLbl.leadingAnchor.constraint(equalTo: headerBar.leadingAnchor, constant: 14),
            titleLbl.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),

            headerBar.topAnchor.constraint(equalTo: container.topAnchor),
            headerBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            headerBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            headerBar.heightAnchor.constraint(equalToConstant: 44),

            body.topAnchor.constraint(equalTo: headerBar.bottomAnchor),
            body.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            body.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return (container, body)
    }

    // MARK: - My Step Card
    private func buildMyStepCard() -> UIView {
        let (card, body) = buildSectionCard(title: "My Step")

        // Add Delete button to header (update mode, top-level steps only)
        if case .update(let step) = mode, step.parentId == nil, let headerBar = card.subviews.first {
            let delBtn = UIButton(type: .system)
            delBtn.setTitle("  Delete", for: .normal)
            delBtn.setTitleColor(.systemRed, for: .normal)
            delBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
            if #available(iOS 13.0, *) {
                let cfg = UIImage.SymbolConfiguration(pointSize: 11, weight: .medium)
                delBtn.setImage(UIImage(systemName: "trash.fill", withConfiguration: cfg), for: .normal)
                delBtn.tintColor = .systemRed
            }
            delBtn.backgroundColor = .white
            delBtn.layer.cornerRadius = 14
            delBtn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 12)
            delBtn.addTarget(self, action: #selector(tappedDeleteStep), for: .touchUpInside)
            delBtn.translatesAutoresizingMaskIntoConstraints = false
            headerBar.addSubview(delBtn)
            NSLayoutConstraint.activate([
                delBtn.trailingAnchor.constraint(equalTo: headerBar.trailingAnchor, constant: -14),
                delBtn.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),
                delBtn.heightAnchor.constraint(equalToConstant: 28)
            ])
        }

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        body.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: body.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: body.bottomAnchor, constant: -14)
        ])

        // Step For
        stack.addArrangedSubview(buildStepForRow())

        // Step Name
        stack.addArrangedSubview(buildLabeledField(
            label: "Step Name *",
            control: wrapInBorderedBox(makeTextField(txtStepName, placeholder: "Enter step name"))
        ))

        // Description
        tvDescription.font = .systemFont(ofSize: 14)
        tvDescription.isScrollEnabled = false
        tvDescription.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        tvDescription.text = "Enter description..."
        tvDescription.textColor = placeholderColor
        tvDescription.delegate = self
        let descBox = UIView()
        descBox.layer.borderColor = UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1).cgColor
        descBox.layer.borderWidth = 1
        descBox.layer.cornerRadius = 6
        descBox.heightAnchor.constraint(greaterThanOrEqualToConstant: 80).isActive = true
        tvDescription.translatesAutoresizingMaskIntoConstraints = false
        descBox.addSubview(tvDescription)
        NSLayoutConstraint.activate([
            tvDescription.topAnchor.constraint(equalTo: descBox.topAnchor),
            tvDescription.leadingAnchor.constraint(equalTo: descBox.leadingAnchor, constant: 4),
            tvDescription.trailingAnchor.constraint(equalTo: descBox.trailingAnchor, constant: -4),
            tvDescription.bottomAnchor.constraint(equalTo: descBox.bottomAnchor)
        ])
        stack.addArrangedSubview(buildLabeledField(label: "Description", control: descBox))

        // Due Date
        styleInputButton(btnDueDate, placeholder: "Select date & time")
        btnDueDate.addTarget(self, action: #selector(tappedDueDate), for: .touchUpInside)
        stack.addArrangedSubview(buildLabeledField(label: "Due Date & Time", control: wrapButtonInBox(btnDueDate)))

        // Status
        let statusLabel = StepStatusOption.all.first(where: { $0.apiValue == selectedStatusApi })?.label ?? "Pending"
        styleInputButton(btnStatus, placeholder: statusLabel)
        btnStatus.addTarget(self, action: #selector(tappedStatus), for: .touchUpInside)
        stack.addArrangedSubview(buildLabeledField(label: "Status", control: wrapButtonInBox(btnStatus)))

        // Hashtag (plain text field)
        txtHashtag.placeholder = "Enter hashtags"
        txtHashtag.font = .systemFont(ofSize: 14)
        txtHashtag.borderStyle = .none
        stack.addArrangedSubview(buildLabeledField(label: "Hashtag", control: wrapInBorderedBox(txtHashtag)))

        // Repeat
        styleInputButton(btnRepeat, placeholder: "Never")
        btnRepeat.addTarget(self, action: #selector(tappedRepeat), for: .touchUpInside)
        stack.addArrangedSubview(buildLabeledField(label: "Repeat", control: wrapButtonInBox(btnRepeat)))

        // Alert + Second Alert (side by side)
        styleInputButton(btnAlert, placeholder: "None")
        btnAlert.addTarget(self, action: #selector(tappedAlert), for: .touchUpInside)
        styleInputButton(btnSecondAlert, placeholder: "None")
        btnSecondAlert.addTarget(self, action: #selector(tappedSecondAlert), for: .touchUpInside)
        stack.addArrangedSubview(buildAlertPairRow())

        // Calendar toggle
        stack.addArrangedSubview(buildCalendarRow())

        // Create Sub Step (update mode only) — full-width teal pill
        if case .update = mode {
            btnCreateSubStep.setTitle("+ Create Sub Step", for: .normal)
            btnCreateSubStep.setTitleColor(.white, for: .normal)
            btnCreateSubStep.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
            btnCreateSubStep.backgroundColor = tealColor
            btnCreateSubStep.layer.cornerRadius = 22
            btnCreateSubStep.addTarget(self, action: #selector(tappedCreateSubStep), for: .touchUpInside)
            btnCreateSubStep.heightAnchor.constraint(equalToConstant: 44).isActive = true
            stack.addArrangedSubview(btnCreateSubStep)
        }

        return card
    }

    private func buildStepForRow() -> UIView {
        let box = UIView()
        box.layer.borderColor = UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1).cgColor
        box.layer.borderWidth = 1
        box.layer.cornerRadius = 6
        box.heightAnchor.constraint(equalToConstant: 48).isActive = true

        let stepForLbl = UILabel()
        stepForLbl.text = "STEP FOR"
        stepForLbl.font = .systemFont(ofSize: 10, weight: .semibold)
        stepForLbl.textColor = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        stepForLbl.translatesAutoresizingMaskIntoConstraints = false

        let chip = UIView()
        chip.backgroundColor = tealColor
        chip.layer.cornerRadius = 14
        chip.translatesAutoresizingMaskIntoConstraints = false

        // Flag icon inside chip
        let chipStack = UIStackView()
        chipStack.axis = .horizontal
        chipStack.spacing = 4
        chipStack.alignment = .center
        chipStack.isUserInteractionEnabled = false
        chipStack.translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 13.0, *) {
            let flagIcon = UIImageView(image: UIImage(systemName: "flag.fill"))
            flagIcon.tintColor = .white
            flagIcon.contentMode = .scaleAspectFit
            flagIcon.widthAnchor.constraint(equalToConstant: 12).isActive = true
            flagIcon.heightAnchor.constraint(equalToConstant: 12).isActive = true
            chipStack.addArrangedSubview(flagIcon)
        }

        lblStepFor.font = .systemFont(ofSize: 13, weight: .medium)
        lblStepFor.textColor = .white
        lblStepFor.numberOfLines = 1
        lblStepFor.translatesAutoresizingMaskIntoConstraints = false
        chipStack.addArrangedSubview(lblStepFor)

        chip.addSubview(chipStack)
        box.addSubview(stepForLbl)
        box.addSubview(chip)

        NSLayoutConstraint.activate([
            stepForLbl.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            stepForLbl.centerYAnchor.constraint(equalTo: box.centerYAnchor),

            chip.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            chip.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            chip.heightAnchor.constraint(equalToConstant: 28),

            chipStack.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 10),
            chipStack.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -10),
            chipStack.centerYAnchor.constraint(equalTo: chip.centerYAnchor)
        ])

        return box
    }

    private func buildAlertPairRow() -> UIView {
        let container = UIView()
        let col1 = buildLabeledField(label: "Alert", control: wrapButtonInBox(btnAlert))
        let col2 = buildLabeledField(label: "Second Alert", control: wrapButtonInBox(btnSecondAlert))
        [col1, col2].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview($0)
        }
        NSLayoutConstraint.activate([
            col1.topAnchor.constraint(equalTo: container.topAnchor),
            col1.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            col1.widthAnchor.constraint(equalTo: container.widthAnchor, multiplier: 0.5, constant: -6),
            col1.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            col2.topAnchor.constraint(equalTo: container.topAnchor),
            col2.leadingAnchor.constraint(equalTo: col1.trailingAnchor, constant: 12),
            col2.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            col2.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    private func buildCalendarRow() -> UIView {
        let container = UIView()
        container.heightAnchor.constraint(equalToConstant: 44).isActive = true
        let lbl = UILabel()
        lbl.text = "Calendar auto reminders"
        lbl.font = .systemFont(ofSize: 14)
        lbl.textColor = UIColor(red: 0.13, green: 0.16, blue: 0.19, alpha: 1)
        switchCalendar.isOn = calendarEnabled
        switchCalendar.onTintColor = goldColor
        switchCalendar.addTarget(self, action: #selector(calendarToggleChanged), for: .valueChanged)
        [lbl, switchCalendar].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview($0)
        }
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            switchCalendar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            switchCalendar.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        return container
    }

    // MARK: - Sub-Steps Card
    private func buildSubStepsCard(substeps: [StepItem]) -> UIView {
        let (card, body) = buildSectionCard(title: "Sub Step List")

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        body.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: body.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: body.bottomAnchor, constant: -12)
        ])
        subStepsBodyStack = stack

        for (index, subStep) in substeps.enumerated() {
            let row = buildSubStepRow(subStep: subStep, index: index + 1)
            if let subId = subStep.id { subStepRowViews[subId] = row }
            stack.addArrangedSubview(row)
        }

        return card
    }

    private func buildSubStepRow(subStep: StepItem, index: Int) -> UIView {
        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 8
        card.layer.borderColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1).cgColor
        card.layer.borderWidth = 1

        // Left teal accent bar
        let accentBar = UIView()
        accentBar.backgroundColor = tealColor
        accentBar.layer.cornerRadius = 3
        accentBar.layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        accentBar.translatesAutoresizingMaskIntoConstraints = false

        // Index
        let indexLbl = UILabel()
        indexLbl.text = "\(index)"
        indexLbl.font = .systemFont(ofSize: 13, weight: .bold)
        indexLbl.textColor = tealColor
        indexLbl.translatesAutoresizingMaskIntoConstraints = false

        // Name
        let nameLbl = UILabel()
        nameLbl.text = subStep.name ?? "—"
        nameLbl.font = .systemFont(ofSize: 13, weight: .medium)
        nameLbl.textColor = UIColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
        nameLbl.numberOfLines = 1
        nameLbl.lineBreakMode = .byTruncatingTail
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        // Status chip
        let statusChip = UILabel()
        statusChip.text = subStep.statusLabel
        statusChip.font = .systemFont(ofSize: 10, weight: .medium)
        statusChip.textColor = UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1)
        statusChip.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
        statusChip.layer.cornerRadius = 8
        statusChip.clipsToBounds = true
        statusChip.textAlignment = .center
        statusChip.translatesAutoresizingMaskIntoConstraints = false

        // Edit button
        let editBtn = UIButton(type: .system)
        editBtn.tintColor = tealColor
        if #available(iOS 13.0, *) {
            editBtn.setImage(UIImage(systemName: "pencil"), for: .normal)
        } else {
            editBtn.setTitle("✎", for: .normal)
        }
        editBtn.translatesAutoresizingMaskIntoConstraints = false
        // Store sub-step ID via tag for the action
        if let subStepId = subStep.id {
            editBtn.tag = subStepId
        }
        editBtn.addTarget(self, action: #selector(tappedEditSubStep(_:)), for: .touchUpInside)

        // Delete button
        let deleteBtn = UIButton(type: .system)
        deleteBtn.tintColor = .systemRed
        if #available(iOS 13.0, *) {
            deleteBtn.setImage(UIImage(systemName: "trash"), for: .normal)
        } else {
            deleteBtn.setTitle("🗑", for: .normal)
        }
        deleteBtn.translatesAutoresizingMaskIntoConstraints = false
        if let subStepId = subStep.id {
            deleteBtn.tag = subStepId
        }
        deleteBtn.addTarget(self, action: #selector(tappedDeleteSubStep(_:)), for: .touchUpInside)

        // Due date row
        let dueStack = UIStackView()
        dueStack.axis = .horizontal
        dueStack.spacing = 4
        dueStack.alignment = .center
        dueStack.translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 13.0, *) {
            let calIcon = UIImageView(image: UIImage(systemName: "calendar"))
            calIcon.tintColor = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
            calIcon.contentMode = .scaleAspectFit
            calIcon.widthAnchor.constraint(equalToConstant: 12).isActive = true
            calIcon.heightAnchor.constraint(equalToConstant: 12).isActive = true
            dueStack.addArrangedSubview(calIcon)
        }

        let dueLbl = UILabel()
        dueLbl.text = formatSubStepDueDate(subStep.dueAt)
        dueLbl.font = .systemFont(ofSize: 11)
        dueLbl.textColor = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        dueStack.addArrangedSubview(dueLbl)

        // Divider
        let divider = UIView()
        divider.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
        divider.translatesAutoresizingMaskIntoConstraints = false

        // Meta - 2 rows of 3 columns matching Android
        let repeatLabel = repeats.first(where: { $0.id == subStep.repeatFrequency })?.name
            ?? (subStep.repeatFrequency.flatMap { $0.isEmpty ? nil : $0 } ?? "—")
        let alertLabel = alerts.first(where: { $0.minutes == subStep.alert1Minutes })?.name ?? "—"
        let alert2Label = alerts.first(where: { $0.minutes == subStep.alert2Minutes })?.name ?? "—"
        let calLabel: String
        if let cal = subStep.autoCalendarReminder { calLabel = cal ? "ON" : "OFF" } else { calLabel = "—" }

        let row1 = UIStackView()
        row1.axis = .horizontal; row1.distribution = .fillEqually
        row1.addArrangedSubview(makeSubStepMetaColumn(title: "Repeat",  value: repeatLabel))
        row1.addArrangedSubview(makeSubStepMetaColumn(title: "Alert",   value: alertLabel))
        row1.addArrangedSubview(makeSubStepMetaColumn(title: "Alert 2", value: alert2Label))

        let row2 = UIStackView()
        row2.axis = .horizontal; row2.distribution = .fillEqually
        row2.addArrangedSubview(makeSubStepMetaColumn(title: "Calendar",    value: calLabel))
        row2.addArrangedSubview(makeSubStepMetaColumn(title: "Hashtag",     value: subStep.hashtag.flatMap { $0.isEmpty ? nil : $0 } ?? "—"))
        let attCount = subStep.attachments?.count ?? 0
        row2.addArrangedSubview(makeSubStepMetaColumn(title: "Attachments", value: attCount > 0 ? "\(attCount)" : "—"))

        let metaStack = UIStackView()
        metaStack.axis = .vertical
        metaStack.spacing = 8
        metaStack.translatesAutoresizingMaskIntoConstraints = false
        metaStack.addArrangedSubview(row1)
        metaStack.addArrangedSubview(row2)

        // Assemble
        [accentBar, indexLbl, nameLbl, statusChip, editBtn, deleteBtn, dueStack, divider, metaStack].forEach {
            card.addSubview($0)
        }

        NSLayoutConstraint.activate([
            accentBar.topAnchor.constraint(equalTo: card.topAnchor),
            accentBar.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            accentBar.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            accentBar.widthAnchor.constraint(equalToConstant: 6),

            indexLbl.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            indexLbl.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 10),

            deleteBtn.topAnchor.constraint(equalTo: card.topAnchor, constant: 8),
            deleteBtn.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -8),
            deleteBtn.widthAnchor.constraint(equalToConstant: 28),
            deleteBtn.heightAnchor.constraint(equalToConstant: 28),

            editBtn.topAnchor.constraint(equalTo: card.topAnchor, constant: 8),
            editBtn.trailingAnchor.constraint(equalTo: deleteBtn.leadingAnchor, constant: -2),
            editBtn.widthAnchor.constraint(equalToConstant: 28),
            editBtn.heightAnchor.constraint(equalToConstant: 28),

            statusChip.centerYAnchor.constraint(equalTo: indexLbl.centerYAnchor),
            statusChip.trailingAnchor.constraint(equalTo: editBtn.leadingAnchor, constant: -6),
            statusChip.heightAnchor.constraint(equalToConstant: 20),
            statusChip.widthAnchor.constraint(greaterThanOrEqualToConstant: 60),

            nameLbl.centerYAnchor.constraint(equalTo: indexLbl.centerYAnchor),
            nameLbl.leadingAnchor.constraint(equalTo: indexLbl.trailingAnchor, constant: 8),
            nameLbl.trailingAnchor.constraint(lessThanOrEqualTo: statusChip.leadingAnchor, constant: -6),

            dueStack.topAnchor.constraint(equalTo: indexLbl.bottomAnchor, constant: 6),
            dueStack.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 10),
            dueStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),

            divider.topAnchor.constraint(equalTo: dueStack.bottomAnchor, constant: 8),
            divider.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 10),
            divider.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
            divider.heightAnchor.constraint(equalToConstant: 1),

            metaStack.topAnchor.constraint(equalTo: divider.bottomAnchor, constant: 8),
            metaStack.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 10),
            metaStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
            metaStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10)
        ])

        return card
    }

    private func makeSubStepMetaColumn(title: String, value: String) -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 2

        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = .systemFont(ofSize: 10, weight: .medium)
        titleLbl.textColor = tealColor

        let valueLbl = UILabel()
        valueLbl.text = value
        valueLbl.font = .systemFont(ofSize: 10)
        valueLbl.textColor = UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1)

        container.addArrangedSubview(titleLbl)
        container.addArrangedSubview(valueLbl)
        return container
    }

    @objc private func tappedEditSubStep(_ sender: UIButton) {
        guard case .update(let step) = mode,
              let substeps = step.substeps,
              let subStep = substeps.first(where: { $0.id == sender.tag }) else { return }
        let vc = UpdateStepVC(mode: .update(step: subStep))
        navigationController?.pushViewController(vc, animated: true)
    }

    @objc private func tappedDeleteStep() {
        guard case .update(let step) = mode, let stepId = step.id else { return }
        let alert = UIAlertController(title: "Delete Step",
            message: "Are you sure you want to delete this step?",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.viewModel.deleteStep(stepId: stepId)
        })
        present(alert, animated: true)
    }

    @objc private func tappedDeleteSubStep(_ sender: UIButton) {
        let subStepId = sender.tag
        let alert = UIAlertController(title: "Delete Sub Step",
            message: "Are you sure you want to delete this sub step?",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.pendingDeleteSubStepId = subStepId
            self?.viewModel.deleteSubStep(subStepId: subStepId)
        })
        present(alert, animated: true)
    }

    // MARK: - Attachment Card
    private func buildAttachmentCard() -> UIView {
        let (card, body) = buildSectionCard(title: "Attachment")

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        body.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: body.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: body.bottomAnchor, constant: -14)
        ])

        // External label row
        let extLabelRow = buildAttachmentLabelRow(title: "External", iconName: "icloud.and.arrow.up",
            color: UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0))
        stack.addArrangedSubview(extLabelRow)

        // External dashed box
        let extDash = DashedBoxButton(
            dashColor: UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1),
            bgColor: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1)
        )
        extDash.heightAnchor.constraint(equalToConstant: 92).isActive = true
        addInnerContent(to: extDash, iconName: "icloud.and.arrow.up",
            text: "Select file from local system",
            color: UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1))
        extDash.addTarget(self, action: #selector(tappedExternalAttachment), for: .touchUpInside)
        stack.addArrangedSubview(extDash)

        // External files list
        let extFilesStack = UIStackView()
        extFilesStack.axis = .vertical
        extFilesStack.spacing = 6
        externalFilesStack = extFilesStack
        if case .update(let step) = mode, let attachments = step.attachments, !attachments.isEmpty {
            for att in attachments {
                extFilesStack.addArrangedSubview(makeFileRow(name: att.displayName))
            }
        }
        stack.addArrangedSubview(extFilesStack)

        // Internal label row
        let intLabelRow = buildAttachmentLabelRow(title: "Internal", iconName: "folder",
            color: goldColor)
        stack.addArrangedSubview(intLabelRow)

        // Internal dashed box
        let intDash = DashedBoxButton(
            dashColor: goldColor,
            bgColor: UIColor(red: 1.0, green: 0.98, blue: 0.9, alpha: 1)
        )
        intDash.heightAnchor.constraint(equalToConstant: 92).isActive = true
        addInnerContent(to: intDash, iconName: "folder", text: "Select from Path Vault", color: goldColor)
        intDash.addTarget(self, action: #selector(tappedInternalAttachment), for: .touchUpInside)
        stack.addArrangedSubview(intDash)

        // Internal files list
        let intFilesStack = UIStackView()
        intFilesStack.axis = .vertical
        intFilesStack.spacing = 6
        internalFilesStack = intFilesStack
        stack.addArrangedSubview(intFilesStack)

        return card
    }

    private func buildAttachmentLabelRow(title: String, iconName: String, color: UIColor) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center

        if #available(iOS 13.0, *) {
            let icon = UIImageView(image: UIImage(systemName: iconName))
            icon.tintColor = color
            icon.contentMode = .scaleAspectFit
            icon.widthAnchor.constraint(equalToConstant: 16).isActive = true
            icon.heightAnchor.constraint(equalToConstant: 16).isActive = true
            row.addArrangedSubview(icon)
        }

        let lbl = UILabel()
        lbl.text = title
        lbl.font = .systemFont(ofSize: 13, weight: .medium)
        lbl.textColor = color
        row.addArrangedSubview(lbl)
        return row
    }

    private func addInnerContent(to dashBox: DashedBoxButton, iconName: String, text: String, color: UIColor) {
        let innerStack = UIStackView()
        innerStack.axis = .vertical
        innerStack.spacing = 6
        innerStack.alignment = .center
        innerStack.isUserInteractionEnabled = false
        innerStack.translatesAutoresizingMaskIntoConstraints = false
        dashBox.addSubview(innerStack)
        NSLayoutConstraint.activate([
            innerStack.centerXAnchor.constraint(equalTo: dashBox.centerXAnchor),
            innerStack.centerYAnchor.constraint(equalTo: dashBox.centerYAnchor)
        ])

        if #available(iOS 13.0, *) {
            let icon = UIImageView(image: UIImage(systemName: iconName))
            icon.tintColor = color
            icon.contentMode = .scaleAspectFit
            icon.widthAnchor.constraint(equalToConstant: 28).isActive = true
            icon.heightAnchor.constraint(equalToConstant: 28).isActive = true
            innerStack.addArrangedSubview(icon)
        }

        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 11)
        lbl.textColor = color
        lbl.textAlignment = .center
        lbl.numberOfLines = 2
        innerStack.addArrangedSubview(lbl)
    }

    // MARK: - User Card
    private func buildUserCard() -> UIView {
        let (card, body) = buildSectionCard(title: "Assign user")

        usersScrollView.showsHorizontalScrollIndicator = false
        usersScrollView.translatesAutoresizingMaskIntoConstraints = false
        usersScrollView.heightAnchor.constraint(equalToConstant: 80).isActive = true

        usersStack.axis = .horizontal
        usersStack.spacing = 12
        usersStack.alignment = .top
        usersStack.translatesAutoresizingMaskIntoConstraints = false
        usersScrollView.addSubview(usersStack)

        NSLayoutConstraint.activate([
            usersStack.topAnchor.constraint(equalTo: usersScrollView.topAnchor),
            usersStack.leadingAnchor.constraint(equalTo: usersScrollView.leadingAnchor),
            usersStack.trailingAnchor.constraint(equalTo: usersScrollView.trailingAnchor),
            usersStack.bottomAnchor.constraint(equalTo: usersScrollView.bottomAnchor),
            usersStack.heightAnchor.constraint(equalTo: usersScrollView.heightAnchor)
        ])

        // Add "+" circle as first item
        usersStack.addArrangedSubview(makeDashedAddCircle())

        usersScrollView.translatesAutoresizingMaskIntoConstraints = false
        body.addSubview(usersScrollView)
        NSLayoutConstraint.activate([
            usersScrollView.topAnchor.constraint(equalTo: body.topAnchor, constant: 14),
            usersScrollView.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 14),
            usersScrollView.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -14),
            usersScrollView.bottomAnchor.constraint(equalTo: body.bottomAnchor, constant: -14)
        ])

        return card
    }

    private func makeDashedAddCircle() -> UIView {
        let container = UIView()
        container.widthAnchor.constraint(equalToConstant: 56).isActive = true

        let circle = DashedCircleButton(dashColor: goldColor)
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.addTarget(self, action: #selector(tappedAddUser), for: .touchUpInside)

        let plusLbl = UILabel()
        plusLbl.text = "+"
        plusLbl.font = .systemFont(ofSize: 24, weight: .light)
        plusLbl.textColor = goldColor
        plusLbl.textAlignment = .center
        plusLbl.isUserInteractionEnabled = false
        plusLbl.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(plusLbl)

        let addLbl = UILabel()
        addLbl.text = "Add"
        addLbl.font = .systemFont(ofSize: 10)
        addLbl.textColor = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        addLbl.textAlignment = .center
        addLbl.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(circle)
        container.addSubview(addLbl)

        NSLayoutConstraint.activate([
            circle.topAnchor.constraint(equalTo: container.topAnchor),
            circle.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            circle.widthAnchor.constraint(equalToConstant: 48),
            circle.heightAnchor.constraint(equalToConstant: 48),

            plusLbl.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            plusLbl.centerYAnchor.constraint(equalTo: circle.centerYAnchor),

            addLbl.topAnchor.constraint(equalTo: circle.bottomAnchor, constant: 3),
            addLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            addLbl.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            addLbl.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return container
    }

    // MARK: - Populate Form
    private func populateForm() {
        switch mode {
        case .update(let step):
            lblStepFor.text = step.steppable?.name ?? "—"
            txtStepName.text = step.name ?? ""
            if let desc = step.description, !desc.isEmpty {
                tvDescription.text = desc
                tvDescription.textColor = darkTextColor
                isDescPlaceholder = false
            }
            txtHashtag.text = step.hashtag ?? ""
            selectedStatusApi = step.status ?? "pending"
            btnStatus.setTitle(step.statusLabel, for: .normal)
            btnStatus.setTitleColor(darkTextColor, for: .normal)

            if let dueAt = step.dueAt, !dueAt.isEmpty {
                let iso = ISO8601DateFormatter()
                iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                var date = iso.date(from: dueAt)
                if date == nil {
                    iso.formatOptions = [.withInternetDateTime]
                    date = iso.date(from: dueAt)
                }
                if let d = date {
                    selectedDate = d
                    btnDueDate.setTitle(formatDate(d), for: .normal)
                    btnDueDate.setTitleColor(darkTextColor, for: .normal)
                }
            }

            if let assigned = step.assignedUsers {
                selectedUsers = assigned.map {
                    MemberUser(userId: $0.id, name: $0.name, email: $0.email, avatar: nil)
                }
                refreshUserCircles()
            }

            if let repeatFreq = step.repeatFrequency, !repeatFreq.isEmpty {
                selectedRepeatApi = repeatFreq
                // Label will be set by refreshLookupDropDowns once lookups arrive
            }

            if let minutes = step.alert1Minutes {
                selectedAlertMinutes = minutes
                // Label will be set by refreshLookupDropDowns once lookups arrive
            }

            if let minutes = step.alert2Minutes {
                selectedSecondAlertMinutes = minutes
                // Label will be set by refreshLookupDropDowns once lookups arrive
            }

            if let cal = step.autoCalendarReminder {
                calendarEnabled = cal
                switchCalendar.isOn = cal
            }

        case .createSubStep(let parent):
            lblStepFor.text = parent.name ?? "—"
        case .create(_, _, let targetName):
            lblStepFor.text = targetName
        }
    }

    // MARK: - DropDowns
    private func setupDropDowns() {
        statusDropDown.anchorView = btnStatus
        statusDropDown.dataSource = StepStatusOption.all.map { $0.label }
        statusDropDown.width = 180
        statusDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self else { return }
            let opt = StepStatusOption.all[index]
            self.selectedStatusApi = opt.apiValue
            self.btnStatus.setTitle(opt.label, for: .normal)
            self.btnStatus.setTitleColor(self.darkTextColor, for: .normal)
        }

        repeatDropDown.anchorView = btnRepeat
        repeatDropDown.dataSource = []
        repeatDropDown.width = 180
        repeatDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.repeats.count else { return }
            let item = self.repeats[index]
            self.selectedRepeatApi = item.id ?? ""
            self.btnRepeat.setTitle(item.name ?? "", for: .normal)
            self.btnRepeat.setTitleColor(self.darkTextColor, for: .normal)
        }

        alertDropDown.anchorView = btnAlert
        alertDropDown.dataSource = []
        alertDropDown.width = 160
        alertDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.alerts.count else { return }
            let item = self.alerts[index]
            self.selectedAlertMinutes = item.minutes
            self.btnAlert.setTitle(item.name ?? "", for: .normal)
            self.btnAlert.setTitleColor(self.darkTextColor, for: .normal)
        }

        secondAlertDropDown.anchorView = btnSecondAlert
        secondAlertDropDown.dataSource = []
        secondAlertDropDown.width = 160
        secondAlertDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.alerts.count else { return }
            let item = self.alerts[index]
            self.selectedSecondAlertMinutes = item.minutes
            self.btnSecondAlert.setTitle(item.name ?? "", for: .normal)
            self.btnSecondAlert.setTitleColor(self.darkTextColor, for: .normal)
        }
    }

    // MARK: - Bind ViewModel
    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message.isEmpty ? "Step saved successfully." : message)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    self?.navigationController?.popViewController(animated: true)
                }
            }
        }
        viewModel.onError = { [weak self] message in
            DispatchQueue.main.async { self?.showToast(message) }
        }
        viewModel.onDeleteSuccess = { [weak self] in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let deletedId = self.pendingDeleteSubStepId,
                   let rowView = self.subStepRowViews[deletedId] {
                    self.subStepsBodyStack?.removeArrangedSubview(rowView)
                    rowView.removeFromSuperview()
                    self.subStepRowViews.removeValue(forKey: deletedId)
                    self.pendingDeleteSubStepId = nil
                    self.showToast("Sub step deleted.")
                } else {
                    // Top-level step deleted
                    self.showToast("Step deleted.")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        self.navigationController?.popViewController(animated: true)
                    }
                }
            }
        }
        viewModel.onLookups = { [weak self] data in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.repeats = data.repeats ?? []
                self.alerts = data.alerts ?? []
                self.refreshLookupDropDowns()
            }
        }
    }

    private func refreshLookupDropDowns() {
        repeatDropDown.dataSource = repeats.map { $0.name ?? "" }
        alertDropDown.dataSource = alerts.map { $0.name ?? "" }
        secondAlertDropDown.dataSource = alerts.map { $0.name ?? "" }

        // Re-apply labels for update mode now that we have API names
        if case .update(let step) = mode {
            if let repeatFreq = step.repeatFrequency,
               let item = repeats.first(where: { $0.id == repeatFreq }) {
                btnRepeat.setTitle(item.name ?? repeatFreq, for: .normal)
                btnRepeat.setTitleColor(darkTextColor, for: .normal)
            }
            if let minutes = step.alert1Minutes,
               let item = alerts.first(where: { $0.minutes == minutes }) {
                btnAlert.setTitle(item.name ?? "\(minutes) min", for: .normal)
                btnAlert.setTitleColor(darkTextColor, for: .normal)
            }
            if let minutes = step.alert2Minutes,
               let item = alerts.first(where: { $0.minutes == minutes }) {
                btnSecondAlert.setTitle(item.name ?? "\(minutes) min", for: .normal)
                btnSecondAlert.setTitleColor(darkTextColor, for: .normal)
            }
        }
    }

    // MARK: - Actions
    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func tappedAction() {
        let name = txtStepName.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !name.isEmpty else { showToast("Step name is required."); return }

        // Build common string params (multipart needs [String: String])
        var strParams: [String: String] = [
            "name": name,
            "description": isDescPlaceholder ? "" : (tvDescription.text ?? ""),
            "status": selectedStatusApi,
            "hashtag": hashtagsString(),
            "repeat_frequency": selectedRepeatApi,
            "repeat_enabled": selectedRepeatApi != "never" ? "true" : "false",
            "auto_calendar_reminder": calendarEnabled ? "true" : "false",
            "is_flagged": "false"
        ]
        if let m = selectedAlertMinutes { strParams["alert_1_minutes"] = "\(m)" }
        if let m = selectedSecondAlertMinutes { strParams["alert_2_minutes"] = "\(m)" }
        if let date = selectedDate {
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime]
            strParams["due_at"] = iso.string(from: date)
        }
        for (i, userId) in selectedUsers.compactMap({ $0.userId }).enumerated() {
            strParams["assigned_users[\(i)]"] = "\(userId)"
        }
        for (i, file) in selectedInternalFiles.enumerated() {
            strParams["internal_attachments[\(i)]"] = "\(file.id)"
        }

        switch mode {
        case .update(let step):
            guard let stepId = step.id else { return }
            if step.parentId != nil {
                viewModel.updateSubStep(subStepId: stepId, params: strParams, files: selectedExternalFiles)
            } else {
                viewModel.updateStep(stepId: stepId, params: strParams, files: selectedExternalFiles)
            }
        case .createSubStep(let parent):
            guard let parentId = parent.id else { return }
            if let type = parent.steppable?.type { strParams["steppable_type"] = type }
            if let steppableId = parent.steppable?.id { strParams["steppable_id"] = "\(steppableId)" }
            viewModel.createSubStep(parentId: parentId, params: strParams, files: selectedExternalFiles)
        case .create(let targetType, let targetId, _):
            strParams["steppable_type"] = targetType
            strParams["steppable_id"] = "\(targetId)"
            viewModel.createStep(params: strParams, files: selectedExternalFiles)
        }
    }

    @objc private func tappedDueDate() {
        let pickerVC = DatePickerSheetVC()
        pickerVC.initialDate = selectedDate ?? Date()
        pickerVC.onDateSelected = { [weak self] date in
            guard let self = self else { return }
            self.selectedDate = date
            self.btnDueDate.setTitle(self.formatDate(date), for: .normal)
            self.btnDueDate.setTitleColor(self.darkTextColor, for: .normal)
        }
        if #available(iOS 15.0, *) {
            pickerVC.modalPresentationStyle = .pageSheet
            if let sheet = pickerVC.sheetPresentationController {
                sheet.detents = [.medium()]
                sheet.prefersGrabberVisible = true
            }
        } else {
            pickerVC.modalPresentationStyle = .formSheet
        }
        present(pickerVC, animated: true)
    }

    @objc private func tappedStatus() { statusDropDown.show() }
    @objc private func tappedRepeat() { repeatDropDown.show() }
    @objc private func tappedAlert() { alertDropDown.show() }
    @objc private func tappedSecondAlert() { secondAlertDropDown.show() }

    @objc private func tappedCreateSubStep() {
        guard case .update(let step) = mode else { return }
        let vc = UpdateStepVC(mode: .createSubStep(parent: step))
        navigationController?.pushViewController(vc, animated: true)
    }

    @objc private func tappedAddUser() {
        let sheet = AddUserBottomSheetVC()
        sheet.preSelectedUserIds = selectedUsers.compactMap { $0.userId }
        sheet.onUsersSelected = { [weak self] users, _ in
            self?.selectedUsers = users
            self?.refreshUserCircles()
        }
        if #available(iOS 15.0, *) {
            sheet.modalPresentationStyle = .pageSheet
            if let sheetCtrl = sheet.sheetPresentationController {
                sheetCtrl.detents = [.medium(), .large()]
                sheetCtrl.prefersGrabberVisible = true
            }
        } else {
            sheet.modalPresentationStyle = .formSheet
        }
        present(sheet, animated: true)
    }

    @objc private func tappedExternalAttachment() {
        let picker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .image, .pdf], asCopy: true)
        } else {
            picker = UIDocumentPickerViewController(documentTypes: ["public.data", "public.image", "com.adobe.pdf"], in: .import)
        }
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    @objc private func tappedInternalAttachment() {
        let picker = VaultPickerVC()
        switch mode {
        case .update(let step):                 picker.pathId = step.steppable?.id
        case .createSubStep(let p):             picker.pathId = p.steppable?.id
        case .create(_, let targetId, _):       picker.pathId = targetId
        }
        picker.onFilesSelected = { [weak self] files in
            guard let self = self else { return }
            self.selectedInternalFiles.append(contentsOf: files)
            DispatchQueue.main.async {
                for file in files {
                    self.internalFilesStack.addArrangedSubview(self.makeInternalFileRow(file: file))
                }
            }
        }
        if #available(iOS 15.0, *) {
            picker.modalPresentationStyle = .pageSheet
            if let sheet = picker.sheetPresentationController {
                sheet.detents = [.large()]
                sheet.prefersGrabberVisible = true
            }
        } else {
            picker.modalPresentationStyle = .formSheet
        }
        present(picker, animated: true)
    }

    private func makeInternalFileRow(file: VaultFileSelection) -> UIView {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let iconView = UIImageView()
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        if #available(iOS 13.0, *) {
            if let mime = file.mimeType, mime.contains("pdf") {
                iconView.image = UIImage(systemName: "doc.richtext.fill")
                iconView.tintColor = .systemRed
            } else {
                iconView.image = UIImage(systemName: "doc.fill")
                iconView.tintColor = .systemBlue
            }
        }

        let nameLabel = UILabel()
        nameLabel.text = file.name
        nameLabel.font = .systemFont(ofSize: 13)
        nameLabel.textColor = UIColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        let sizeLabel = UILabel()
        sizeLabel.text = formatFileSize(file.size)
        sizeLabel.font = .systemFont(ofSize: 12)
        sizeLabel.textColor = .darkGray
        sizeLabel.translatesAutoresizingMaskIntoConstraints = false

        let deleteBtn = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            deleteBtn.setImage(UIImage(systemName: "trash"), for: .normal)
            deleteBtn.tintColor = .systemRed
        } else {
            deleteBtn.setTitle("🗑", for: .normal)
        }
        deleteBtn.tag = file.id
        deleteBtn.translatesAutoresizingMaskIntoConstraints = false
        deleteBtn.addTarget(self, action: #selector(removeInternalFile(_:)), for: .touchUpInside)

        [iconView, nameLabel, sizeLabel, deleteBtn].forEach { row.addSubview($0) }

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            iconView.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 20),
            iconView.heightAnchor.constraint(equalToConstant: 20),

            deleteBtn.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            deleteBtn.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            deleteBtn.widthAnchor.constraint(equalToConstant: 28),
            deleteBtn.heightAnchor.constraint(equalToConstant: 28),

            sizeLabel.trailingAnchor.constraint(equalTo: deleteBtn.leadingAnchor, constant: -6),
            sizeLabel.centerYAnchor.constraint(equalTo: row.centerYAnchor),

            nameLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            nameLabel.trailingAnchor.constraint(lessThanOrEqualTo: sizeLabel.leadingAnchor, constant: -6),
            nameLabel.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])

        return row
    }

    @objc private func removeInternalFile(_ sender: UIButton) {
        selectedInternalFiles.removeAll { $0.id == sender.tag }
        guard let rowView = sender.superview else { return }
        internalFilesStack.removeArrangedSubview(rowView)
        rowView.removeFromSuperview()
    }

    private func formatFileSize(_ bytes: Int?) -> String {
        guard let b = bytes, b > 0 else { return "" }
        if b < 1024 { return "\(b) B" }
        let kb = Double(b) / 1024.0
        if kb < 1024 { return String(format: "%.1f kB", kb) }
        return String(format: "%.1f MB", kb / 1024.0)
    }

    @objc private func calendarToggleChanged(_ s: UISwitch) { calendarEnabled = s.isOn }

    @objc private func removeUser(_ sender: UIButton) {
        selectedUsers.removeAll { $0.userId == sender.tag }
        refreshUserCircles()
    }

    // MARK: - User Circles
    private func refreshUserCircles() {
        // Keep the first item (the "+" add circle)
        let addCircle = usersStack.arrangedSubviews.first
        usersStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let addCircle = addCircle { usersStack.addArrangedSubview(addCircle) }

        for user in selectedUsers {
            usersStack.addArrangedSubview(makeUserCircle(user: user))
        }
    }

    private func makeUserCircle(user: MemberUser) -> UIView {
        let container = UIView()
        container.widthAnchor.constraint(equalToConstant: 56).isActive = true

        let circle = UIView()
        circle.backgroundColor = tealColor
        circle.layer.cornerRadius = 24
        circle.translatesAutoresizingMaskIntoConstraints = false

        let initials = UILabel()
        initials.text = String((user.name ?? "?").prefix(2)).uppercased()
        initials.textColor = .white
        initials.font = .systemFont(ofSize: 14, weight: .semibold)
        initials.textAlignment = .center
        initials.translatesAutoresizingMaskIntoConstraints = false

        let removeBadge = UIButton(type: .system)
        removeBadge.backgroundColor = .systemRed
        removeBadge.layer.cornerRadius = 10
        removeBadge.translatesAutoresizingMaskIntoConstraints = false
        removeBadge.tag = user.userId ?? 0
        removeBadge.addTarget(self, action: #selector(removeUser(_:)), for: .touchUpInside)
        if #available(iOS 13.0, *) {
            let cfg = UIImage.SymbolConfiguration(pointSize: 8, weight: .bold)
            removeBadge.setImage(UIImage(systemName: "trash.fill", withConfiguration: cfg), for: .normal)
            removeBadge.tintColor = .white
        } else {
            removeBadge.setTitle("x", for: .normal)
            removeBadge.setTitleColor(.white, for: .normal)
            removeBadge.titleLabel?.font = .systemFont(ofSize: 9, weight: .bold)
        }

        let nameLbl = UILabel()
        nameLbl.text = (user.name ?? "").components(separatedBy: " ").first ?? ""
        nameLbl.font = .systemFont(ofSize: 10)
        nameLbl.textAlignment = .center
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        circle.addSubview(initials)
        circle.addSubview(removeBadge)
        container.addSubview(circle)
        container.addSubview(nameLbl)

        NSLayoutConstraint.activate([
            circle.topAnchor.constraint(equalTo: container.topAnchor),
            circle.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            circle.widthAnchor.constraint(equalToConstant: 48),
            circle.heightAnchor.constraint(equalToConstant: 48),

            initials.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            initials.centerYAnchor.constraint(equalTo: circle.centerYAnchor),

            removeBadge.bottomAnchor.constraint(equalTo: circle.bottomAnchor, constant: 2),
            removeBadge.trailingAnchor.constraint(equalTo: circle.trailingAnchor, constant: 2),
            removeBadge.widthAnchor.constraint(equalToConstant: 20),
            removeBadge.heightAnchor.constraint(equalToConstant: 20),

            nameLbl.topAnchor.constraint(equalTo: circle.bottomAnchor, constant: 3),
            nameLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            nameLbl.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            nameLbl.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return container
    }

    // MARK: - File Row
    private func makeFileRow(name: String) -> UIView {
        let row = FileRowView()
        row.configure(name: name)
        row.heightAnchor.constraint(equalToConstant: 36).isActive = true
        return row
    }


    // MARK: - Layout Helpers
    private var placeholderColor: UIColor { UIColor(red: 0.67, green: 0.67, blue: 0.67, alpha: 1) }
    private var darkTextColor: UIColor { UIColor(red: 0.13, green: 0.16, blue: 0.19, alpha: 1) }

    // MARK: - Hashtag Chips

    private func buildHashtagChipsField() -> UIView {
        let container = UIView()
        container.layer.borderColor = UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1).cgColor
        container.layer.borderWidth = 1
        container.layer.cornerRadius = 6

        let vStack = UIStackView()
        vStack.axis = .vertical
        vStack.spacing = 6
        vStack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(vStack)

        // Chips row (wrapping horizontal stack)
        let chipsStack = UIStackView()
        chipsStack.axis = .horizontal
        chipsStack.spacing = 6
        chipsStack.alignment = .center
        chipsStack.distribution = .fill
        // Store reference for rebuilds
        self.hashtagChipsStack = chipsStack

        // Input field
        txtHashtag.placeholder = "Type & press space or return"
        txtHashtag.font = .systemFont(ofSize: 14)
        txtHashtag.borderStyle = .none
        txtHashtag.returnKeyType = .done
        txtHashtag.addTarget(self, action: #selector(hashtagEditingChanged), for: .editingChanged)
        txtHashtag.delegate = self

        vStack.addArrangedSubview(chipsStack)
        vStack.addArrangedSubview(txtHashtag)

        NSLayoutConstraint.activate([
            vStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            vStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            vStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            vStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
            txtHashtag.heightAnchor.constraint(equalToConstant: 28),
        ])

        rebuildHashtagChips()
        return container
    }

    private func rebuildHashtagChips() {
        guard let stack = hashtagChipsStack else { return }
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (i, tag) in hashtags.enumerated() {
            let chip = makeHashtagChip(tag, index: i)
            stack.addArrangedSubview(chip)
        }
        stack.isHidden = hashtags.isEmpty
    }

    private func makeHashtagChip(_ tag: String, index: Int) -> UIView {
        let chip = UIView()
        chip.backgroundColor = tealColor.withAlphaComponent(0.15)
        chip.layer.cornerRadius = 12
        chip.layer.borderWidth = 1
        chip.layer.borderColor = tealColor.withAlphaComponent(0.5).cgColor

        let lbl = UILabel()
        lbl.text = tag.hasPrefix("#") ? tag : "#\(tag)"
        lbl.font = .systemFont(ofSize: 12)
        lbl.textColor = tealColor
        lbl.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(lbl)

        let xBtn = UIButton(type: .system)
        xBtn.setTitle("×", for: .normal)
        xBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        xBtn.setTitleColor(tealColor, for: .normal)
        xBtn.tag = index
        xBtn.addTarget(self, action: #selector(removeHashtag(_:)), for: .touchUpInside)
        xBtn.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(xBtn)

        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 8),
            lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            xBtn.leadingAnchor.constraint(equalTo: lbl.trailingAnchor, constant: 2),
            xBtn.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -6),
            xBtn.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            xBtn.widthAnchor.constraint(equalToConstant: 20),
            chip.heightAnchor.constraint(equalToConstant: 26),
        ])
        return chip
    }

    @objc private func hashtagEditingChanged() {
        guard let text = txtHashtag.text, text.hasSuffix(" ") else { return }
        commitHashtagInput()
    }

    @objc private func removeHashtag(_ sender: UIButton) {
        let idx = sender.tag
        guard idx < hashtags.count else { return }
        hashtags.remove(at: idx)
        rebuildHashtagChips()
    }

    private func commitHashtagInput() {
        let raw = (txtHashtag.text ?? "").trimmingCharacters(in: .whitespaces)
        let tag = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
        guard !tag.isEmpty else { txtHashtag.text = ""; return }
        hashtags.append(tag)
        txtHashtag.text = ""
        rebuildHashtagChips()
    }

    private func hashtagsString() -> String {
        return txtHashtag.text?.trimmingCharacters(in: .whitespaces) ?? ""
    }

    private func makeTextField(_ field: UITextField, placeholder: String) -> UITextField {
        field.placeholder = placeholder
        field.font = .systemFont(ofSize: 14)
        field.borderStyle = .none
        return field
    }

    private func wrapInBorderedBox(_ control: UIView) -> UIView {
        let box = UIView()
        box.layer.borderColor = UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1).cgColor
        box.layer.borderWidth = 1
        box.layer.cornerRadius = 6
        box.heightAnchor.constraint(equalToConstant: 44).isActive = true
        control.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(control)
        NSLayoutConstraint.activate([
            control.topAnchor.constraint(equalTo: box.topAnchor),
            control.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            control.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            control.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])
        return box
    }

    private func wrapButtonInBox(_ btn: UIButton) -> UIView {
        let box = UIView()
        box.layer.borderColor = UIColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1).cgColor
        box.layer.borderWidth = 1
        box.layer.cornerRadius = 6
        box.heightAnchor.constraint(equalToConstant: 44).isActive = true
        btn.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(btn)
        NSLayoutConstraint.activate([
            btn.topAnchor.constraint(equalTo: box.topAnchor),
            btn.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8),
            btn.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -8),
            btn.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])
        return box
    }

    private func styleInputButton(_ btn: UIButton, placeholder: String) {
        btn.setTitle(placeholder, for: .normal)
        btn.setTitleColor(placeholderColor, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 14)
        btn.contentHorizontalAlignment = .left
        if #available(iOS 13.0, *) {
            let cfg = UIImage.SymbolConfiguration(pointSize: 10, weight: .medium)
            btn.setImage(UIImage(systemName: "chevron.down", withConfiguration: cfg), for: .normal)
            btn.tintColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1)
            btn.semanticContentAttribute = .forceRightToLeft
            btn.imageEdgeInsets = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 0)
        }
    }

    private func buildLabeledField(label: String, control: UIView) -> UIView {
        let container = UIView()
        let lbl = UILabel()
        lbl.text = label
        lbl.font = .systemFont(ofSize: 12, weight: .medium)
        lbl.textColor = tealColor
        [lbl, control].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview($0)
        }
        NSLayoutConstraint.activate([
            lbl.topAnchor.constraint(equalTo: container.topAnchor),
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            lbl.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            control.topAnchor.constraint(equalTo: lbl.bottomAnchor, constant: 4),
            control.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            control.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            control.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    private func formatDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d, yyyy h:mm a"
        return fmt.string(from: date)
    }

    private func formatSubStepDueDate(_ dueAt: String?) -> String {
        guard let dueAt = dueAt, !dueAt.isEmpty else { return "—" }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = iso.date(from: dueAt)
        if date == nil {
            iso.formatOptions = [.withInternetDateTime]
            date = iso.date(from: dueAt)
        }
        guard let d = date else { return dueAt }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d, yyyy h:mm a"
        return fmt.string(from: d)
    }
}

// MARK: - UITextViewDelegate
extension UpdateStepVC: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if isDescPlaceholder {
            textView.text = ""
            textView.textColor = darkTextColor
            isDescPlaceholder = false
        }
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = "Enter description..."
            textView.textColor = placeholderColor
            isDescPlaceholder = true
        }
    }
}

// MARK: - UITextFieldDelegate (hashtag input)
extension UpdateStepVC: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == txtHashtag {
            commitHashtagInput()
            return false
        }
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UIDocumentPickerDelegate
extension UpdateStepVC: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first, let data = try? Data(contentsOf: url) else { return }
        let fileName = url.lastPathComponent
        let mimeType = mimeTypeFor(url: url)
        let file = MultipartFile(
            key: "external_attachments[]",
            fileName: fileName,
            data: data,
            mimeType: mimeType
        )
        selectedExternalFiles.append(file)
        DispatchQueue.main.async {
            let row = self.makeFileRow(name: fileName)
            self.externalFilesStack.addArrangedSubview(row)
        }
    }

    private func mimeTypeFor(url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "pdf": return "application/pdf"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "doc": return "application/msword"
        case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        case "xls": return "application/vnd.ms-excel"
        case "xlsx": return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        case "mp4": return "video/mp4"
        case "mov": return "video/quicktime"
        default: return "application/octet-stream"
        }
    }
}

// MARK: - DashedBoxButton
class DashedBoxButton: UIButton {
    private let dashColor: UIColor
    private let boxBgColor: UIColor
    private var dashLayer: CAShapeLayer?

    init(dashColor: UIColor, bgColor: UIColor) {
        self.dashColor = dashColor
        self.boxBgColor = bgColor
        super.init(frame: .zero)
        backgroundColor = bgColor
        layer.cornerRadius = 8
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        dashLayer?.removeFromSuperlayer()
        let shape = CAShapeLayer()
        shape.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: 8).cgPath
        shape.strokeColor = dashColor.cgColor
        shape.fillColor = UIColor.clear.cgColor
        shape.lineWidth = 1.5
        shape.lineDashPattern = [6, 4]
        layer.addSublayer(shape)
        dashLayer = shape
    }
}

// MARK: - DashedCircleButton
class DashedCircleButton: UIButton {
    private let dashColor: UIColor
    private var dashLayer: CAShapeLayer?

    init(dashColor: UIColor) {
        self.dashColor = dashColor
        super.init(frame: .zero)
        backgroundColor = UIColor(red: 1.0, green: 0.98, blue: 0.9, alpha: 1)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        dashLayer?.removeFromSuperlayer()
        let shape = CAShapeLayer()
        shape.path = UIBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1)).cgPath
        shape.strokeColor = dashColor.cgColor
        shape.fillColor = UIColor.clear.cgColor
        shape.lineWidth = 1.5
        shape.lineDashPattern = [5, 3]
        layer.addSublayer(shape)
        dashLayer = shape
    }
}

// MARK: - FileRowView
class FileRowView: UIView {
    var onDelete: (() -> Void)?

    private let iconLbl = UILabel()
    private let nameLbl = UILabel()
    private let deleteBtn = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0.96, alpha: 1)
        layer.cornerRadius = 6
        setupViews()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupViews() {
        iconLbl.text = "📄"
        iconLbl.font = .systemFont(ofSize: 14)
        iconLbl.translatesAutoresizingMaskIntoConstraints = false

        nameLbl.font = .systemFont(ofSize: 11)
        nameLbl.textColor = UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1)
        nameLbl.numberOfLines = 1
        nameLbl.lineBreakMode = .byTruncatingMiddle
        nameLbl.translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 13.0, *) {
            deleteBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            deleteBtn.tintColor = .systemRed
        } else {
            deleteBtn.setTitle("×", for: .normal)
            deleteBtn.setTitleColor(.red, for: .normal)
        }
        deleteBtn.translatesAutoresizingMaskIntoConstraints = false
        deleteBtn.addTarget(self, action: #selector(tappedDelete), for: .touchUpInside)

        addSubview(iconLbl)
        addSubview(nameLbl)
        addSubview(deleteBtn)

        NSLayoutConstraint.activate([
            iconLbl.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            iconLbl.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconLbl.widthAnchor.constraint(equalToConstant: 20),

            deleteBtn.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            deleteBtn.centerYAnchor.constraint(equalTo: centerYAnchor),
            deleteBtn.widthAnchor.constraint(equalToConstant: 22),
            deleteBtn.heightAnchor.constraint(equalToConstant: 22),

            nameLbl.leadingAnchor.constraint(equalTo: iconLbl.trailingAnchor, constant: 4),
            nameLbl.trailingAnchor.constraint(equalTo: deleteBtn.leadingAnchor, constant: -4),
            nameLbl.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    func configure(name: String) {
        nameLbl.text = name
        onDelete = { [weak self] in
            guard let self = self else { return }
            if let stack = self.superview as? UIStackView {
                stack.removeArrangedSubview(self)
            }
            self.removeFromSuperview()
        }
    }

    @objc private func tappedDelete() { onDelete?() }
}

// MARK: - DatePickerSheetVC
class DatePickerSheetVC: UIViewController {

    var initialDate: Date = Date()
    var onDateSelected: ((Date) -> Void)?

    private let datePicker = UIDatePicker()
    private let titleLabel = UILabel()
    private let doneButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        datePicker.datePickerMode = .dateAndTime
        datePicker.minimumDate = Date()
        datePicker.date = initialDate
        if #available(iOS 13.4, *) {
            datePicker.preferredDatePickerStyle = .wheels
        }

        titleLabel.text = "Due Date & Time"
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textAlignment = .center

        doneButton.setTitle("Done", for: .normal)
        doneButton.setTitleColor(.white, for: .normal)
        doneButton.backgroundColor = UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0)
        doneButton.layer.cornerRadius = 10
        doneButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        doneButton.addTarget(self, action: #selector(tappedDone), for: .touchUpInside)

        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.setTitleColor(.gray, for: .normal)
        cancelButton.addTarget(self, action: #selector(tappedCancel), for: .touchUpInside)

        [titleLabel, datePicker, doneButton, cancelButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            datePicker.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            datePicker.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            datePicker.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            doneButton.topAnchor.constraint(equalTo: datePicker.bottomAnchor, constant: 16),
            doneButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            doneButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            doneButton.heightAnchor.constraint(equalToConstant: 44),

            cancelButton.topAnchor.constraint(equalTo: doneButton.bottomAnchor, constant: 8),
            cancelButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    @objc private func tappedDone() {
        onDateSelected?(datePicker.date)
        dismiss(animated: true)
    }

    @objc private func tappedCancel() {
        dismiss(animated: true)
    }
}
