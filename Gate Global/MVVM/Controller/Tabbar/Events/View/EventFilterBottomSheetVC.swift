//
//  EventFilterBottomSheetVC.swift
//  Gate Global
//

import UIKit

// MARK: - EventFilter model

struct EventFilter {
    var pathId: Int?
    var pathName: String?
    var trackId: Int?
    var trackName: String?
    var destinationId: Int?
    var destinationName: String?
    var status: String?
    var from: String?   // yyyy-MM-dd
    var to: String?     // yyyy-MM-dd

    var activeCount: Int {
        [pathId != nil, trackId != nil, destinationId != nil,
         status != nil, from != nil, to != nil].filter { $0 }.count
    }

    static var empty: EventFilter { EventFilter() }
}

// MARK: - Delegate

protocol EventFilterBottomSheetDelegate: AnyObject {
    func didApplyFilter(_ filter: EventFilter)
}

// MARK: - VC

class EventFilterBottomSheetVC: UIViewController {

    weak var delegate: EventFilterBottomSheetDelegate?
    private var currentFilter: EventFilter

    // Data
    private var paths: [PathModel] = []
    private var tracks: [Track] = []
    private var destinations: [Destination] = []
    private let statuses = ["Upcoming", "Completed", "Cancelled"]

    // Colors
    private let teal = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0)
    private let borderGray = UIColor(red: 0.812, green: 0.831, blue: 0.847, alpha: 1.0) // #CFD4D8 — matches Android bg_filter_field stroke
    private let labelGray = UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1.0)

    // Sheet
    private let sheetView = UIView()
    private let headerView = UIView()
    private let lblTitle = UILabel()
    private let btnClose = UIButton(type: .system)
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Field boxes (the visible bordered inputs)
    private let boxPath = UIView()
    private let boxTrack = UIView()
    private let boxDest = UIView()
    private let boxStatus = UIView()
    private let boxFrom = UIView()
    private let boxTo = UIView()

    // Field value buttons
    private let btnPath = UIButton(type: .system)
    private let btnTrack = UIButton(type: .system)
    private let btnDest = UIButton(type: .system)
    private let btnStatus = UIButton(type: .system)
    private let btnFrom = UIButton(type: .system)
    private let btnTo = UIButton(type: .system)

    // Chevron images (to rotate)
    private let chevronPath = UIImageView()
    private let chevronTrack = UIImageView()
    private let chevronDest = UIImageView()
    private let chevronStatus = UIImageView()
    private let chevronFrom = UIImageView()
    private let chevronTo = UIImageView()

    // Inline dropdown option containers (hidden by default)
    private let dropPath = UIView()
    private let dropTrack = UIView()
    private let dropDest = UIView()
    private let dropStatus = UIView()
    private let dropFrom = UIView()
    private let dropTo = UIView()

    // Currently expanded drop view
    private weak var currentDrop: UIView?

    // Bottom buttons
    private let btnClear = UIButton(type: .system)
    private let btnApply = UIButton(type: .system)

    // Date formatters
    private let apiDateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    private let displayDateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "dd MMM yyyy"; return f
    }()

    // MARK: - Init

    init(currentFilter: EventFilter) {
        self.currentFilter = currentFilter
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        setupSheet()
        setupHeader()
        setupScrollContent()
        setupBottomButtons()
        applyCurrentFilter()
        loadPaths()

        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedOverlay(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateIn()
    }

    // MARK: - Sheet

    private func setupSheet() {
        sheetView.backgroundColor = .white
        sheetView.layer.cornerRadius = 20
        sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheetView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sheetView)
        // Sheet bottom is always pinned; height is content-driven (no fixed multiplier).
        // greaterThanOrEqualTo cap stops it going above safe area like Android MaxHeightScrollView.
        let maxTop = sheetView.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 60)
        maxTop.priority = .required
        NSLayoutConstraint.activate([
            sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            maxTop,
        ])
        sheetView.transform = CGAffineTransform(translationX: 0, y: UIScreen.main.bounds.height)
    }

    private func setupHeader() {
        headerView.backgroundColor = teal
        headerView.layer.cornerRadius = 20
        headerView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        headerView.translatesAutoresizingMaskIntoConstraints = false
        sheetView.addSubview(headerView)

        lblTitle.text = "Filter events"
        lblTitle.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        lblTitle.textColor = .white
        lblTitle.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(lblTitle)

        btnClose.setImage(UIImage(systemName: "xmark")?.withRenderingMode(.alwaysTemplate), for: .normal)
        btnClose.tintColor = .white
        btnClose.translatesAutoresizingMaskIntoConstraints = false
        btnClose.addTarget(self, action: #selector(tappedClose), for: .touchUpInside)
        headerView.addSubview(btnClose)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: sheetView.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 56),
            lblTitle.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 20),
            lblTitle.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            btnClose.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            btnClose.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            btnClose.widthAnchor.constraint(equalToConstant: 32),
            btnClose.heightAnchor.constraint(equalToConstant: 32),
        ])
    }

    // MARK: - Scroll content

    private func setupScrollContent() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        sheetView.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 0
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        // PATH field + its dropdown
        contentStack.addArrangedSubview(makeFieldRow(
            label: "PATH", box: boxPath, btn: btnPath, chevron: chevronPath,
            placeholder: "All Paths", action: #selector(tappedPath)
        ))
        setupInlineDrop(dropPath, in: contentStack)

        // TRACK
        contentStack.addArrangedSubview(makeFieldRow(
            label: "TRACK", box: boxTrack, btn: btnTrack, chevron: chevronTrack,
            placeholder: "All Tracks", action: #selector(tappedTrack)
        ))
        setupInlineDrop(dropTrack, in: contentStack)

        // DESTINATION
        contentStack.addArrangedSubview(makeFieldRow(
            label: "DESTINATION", box: boxDest, btn: btnDest, chevron: chevronDest,
            placeholder: "All Destinations", action: #selector(tappedDest)
        ))
        setupInlineDrop(dropDest, in: contentStack)

        // STATUS
        contentStack.addArrangedSubview(makeFieldRow(
            label: "STATUS", box: boxStatus, btn: btnStatus, chevron: chevronStatus,
            placeholder: "All Status", action: #selector(tappedStatus)
        ))
        setupInlineDrop(dropStatus, in: contentStack)

        // FROM DATE + TO DATE side by side
        contentStack.addArrangedSubview(makeDateRow())
        setupInlineDrop(dropFrom, in: contentStack)
        setupInlineDrop(dropTo, in: contentStack)

        // Wrap scrollView to content height by default; can grow when date picker expands.
        let wrapHeight = scrollView.heightAnchor.constraint(equalTo: contentStack.heightAnchor)
        wrapHeight.priority = .defaultHigh
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            wrapHeight,
        ])
    }

    private func setupBottomButtons() {
        let buttonContainer = UIView()
        buttonContainer.translatesAutoresizingMaskIntoConstraints = false
        sheetView.addSubview(buttonContainer)

        let sep = UIView()
        sep.backgroundColor = UIColor.systemGray5
        sep.translatesAutoresizingMaskIntoConstraints = false
        buttonContainer.addSubview(sep)

        // Android bg_vault_cancel: white fill, #5B6B7B gray border + text
        let grayMuted = UIColor(red: 0.357, green: 0.420, blue: 0.482, alpha: 1) // #5B6B7B
        btnClear.setTitle("Clear", for: .normal)
        btnClear.setTitleColor(grayMuted, for: .normal)
        btnClear.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        btnClear.layer.cornerRadius = 22
        btnClear.layer.borderWidth = 1
        btnClear.layer.borderColor = grayMuted.cgColor
        btnClear.backgroundColor = .white
        btnClear.contentEdgeInsets = UIEdgeInsets(top: 0, left: 22, bottom: 0, right: 22)
        btnClear.translatesAutoresizingMaskIntoConstraints = false
        btnClear.addTarget(self, action: #selector(tappedClear), for: .touchUpInside)
        buttonContainer.addSubview(btnClear)

        // Android bg_button_primary_pill: colorPrimary fill, no border
        btnApply.setTitle("Apply", for: .normal)
        btnApply.setTitleColor(.white, for: .normal)
        btnApply.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        btnApply.layer.cornerRadius = 22
        btnApply.backgroundColor = teal
        btnApply.contentEdgeInsets = UIEdgeInsets(top: 0, left: 26, bottom: 0, right: 26)
        btnApply.translatesAutoresizingMaskIntoConstraints = false
        btnApply.addTarget(self, action: #selector(tappedApply), for: .touchUpInside)
        buttonContainer.addSubview(btnApply)

        // Android: gravity="end" — buttons right-aligned, wrap_content width
        NSLayoutConstraint.activate([
            buttonContainer.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            buttonContainer.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            buttonContainer.bottomAnchor.constraint(equalTo: sheetView.safeAreaLayoutGuide.bottomAnchor),
            buttonContainer.heightAnchor.constraint(equalToConstant: 70),
            scrollView.bottomAnchor.constraint(equalTo: buttonContainer.topAnchor),

            sep.topAnchor.constraint(equalTo: buttonContainer.topAnchor),
            sep.leadingAnchor.constraint(equalTo: buttonContainer.leadingAnchor),
            sep.trailingAnchor.constraint(equalTo: buttonContainer.trailingAnchor),
            sep.heightAnchor.constraint(equalToConstant: 1),

            btnApply.trailingAnchor.constraint(equalTo: buttonContainer.trailingAnchor, constant: -12),
            btnApply.centerYAnchor.constraint(equalTo: buttonContainer.centerYAnchor),
            btnApply.heightAnchor.constraint(equalToConstant: 42),

            btnClear.trailingAnchor.constraint(equalTo: btnApply.leadingAnchor, constant: -8),
            btnClear.centerYAnchor.constraint(equalTo: buttonContainer.centerYAnchor),
            btnClear.heightAnchor.constraint(equalToConstant: 42),
        ])
    }

    // MARK: - Row builders

    private func makeFieldRow(label: String, box: UIView, btn: UIButton,
                               chevron: UIImageView, placeholder: String, action: Selector) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let lbl = UILabel()
        lbl.text = label
        lbl.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        lbl.textColor = labelGray
        lbl.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(lbl)

        box.layer.cornerRadius = 8
        box.layer.borderWidth = 1
        box.layer.borderColor = borderGray.cgColor
        box.backgroundColor = .white
        box.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(box)

        btn.setTitle(placeholder, for: .normal)
        btn.setTitleColor(labelGray, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 15)
        btn.contentHorizontalAlignment = .left
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.addTarget(self, action: action, for: .touchUpInside)
        box.addSubview(btn)

        chevron.image = UIImage(named: "ic_down_arrow")?.withRenderingMode(.alwaysTemplate)
        chevron.tintColor = UIColor(red: 0.537, green: 0.537, blue: 0.537, alpha: 1) // #898989
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(chevron)

        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(equalToConstant: 82),
            lbl.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            box.topAnchor.constraint(equalTo: lbl.bottomAnchor, constant: 6),
            box.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            box.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            box.heightAnchor.constraint(equalToConstant: 48),
            btn.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            btn.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -4),
            btn.topAnchor.constraint(equalTo: box.topAnchor),
            btn.bottomAnchor.constraint(equalTo: box.bottomAnchor),
            chevron.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            chevron.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 16),
            chevron.heightAnchor.constraint(equalToConstant: 16),
        ])
        return container
    }

    private func makeDateRow() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        func makeLabel(_ text: String) -> UILabel {
            let l = UILabel()
            l.text = text
            l.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
            l.textColor = labelGray
            l.translatesAutoresizingMaskIntoConstraints = false
            return l
        }

        let lblFrom = makeLabel("FROM DATE")
        let lblTo = makeLabel("TO DATE")
        container.addSubview(lblFrom)
        container.addSubview(lblTo)

        for (box, btn, chevron, action) in [
            (boxFrom, btnFrom, chevronFrom, #selector(tappedFrom)),
            (boxTo, btnTo, chevronTo, #selector(tappedTo))
        ] as [(UIView, UIButton, UIImageView, Selector)] {
            box.layer.cornerRadius = 8
            box.layer.borderWidth = 1
            box.layer.borderColor = borderGray.cgColor
            box.backgroundColor = .white
            box.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(box)

            btn.setTitle("Select date", for: .normal)
            btn.setTitleColor(labelGray, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            btn.contentHorizontalAlignment = .left
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.addTarget(self, action: action, for: .touchUpInside)
            box.addSubview(btn)

            chevron.image = UIImage(named: "ic_down_arrow")?.withRenderingMode(.alwaysTemplate)
            chevron.tintColor = UIColor(red: 0.537, green: 0.537, blue: 0.537, alpha: 1) // #898989
            chevron.contentMode = .scaleAspectFit
            chevron.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(chevron)

            NSLayoutConstraint.activate([
                btn.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 10),
                btn.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -2),
                btn.topAnchor.constraint(equalTo: box.topAnchor),
                btn.bottomAnchor.constraint(equalTo: box.bottomAnchor),
                chevron.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -10),
                chevron.centerYAnchor.constraint(equalTo: box.centerYAnchor),
                chevron.widthAnchor.constraint(equalToConstant: 16),
                chevron.heightAnchor.constraint(equalToConstant: 16),
            ])
        }

        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(equalToConstant: 90),
            lblFrom.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            lblFrom.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            lblTo.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            lblTo.leadingAnchor.constraint(equalTo: container.centerXAnchor, constant: 8),
            boxFrom.topAnchor.constraint(equalTo: lblFrom.bottomAnchor, constant: 6),
            boxFrom.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            boxFrom.trailingAnchor.constraint(equalTo: container.centerXAnchor, constant: -8),
            boxFrom.heightAnchor.constraint(equalToConstant: 48),
            boxTo.topAnchor.constraint(equalTo: lblTo.bottomAnchor, constant: 6),
            boxTo.leadingAnchor.constraint(equalTo: container.centerXAnchor, constant: 8),
            boxTo.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            boxTo.heightAnchor.constraint(equalToConstant: 48),
        ])
        return container
    }

    /// Adds an inline drop container to contentStack, hidden by default
    private func setupInlineDrop(_ drop: UIView, in stack: UIStackView) {
        drop.backgroundColor = .white
        drop.clipsToBounds = true
        drop.isHidden = true
        drop.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(drop)
    }

    // MARK: - Inline dropdown show/hide

    private func showOptions(_ options: [(String, () -> Void)], in drop: UIView, chevron: UIImageView) {
        // If already open, close it
        if drop == currentDrop {
            closeCurrent()
            return
        }
        closeCurrent()

        // Build option buttons
        drop.subviews.forEach { $0.removeFromSuperview() }

        let optionBox = UIView()
        optionBox.backgroundColor = .white
        optionBox.layer.cornerRadius = 8
        optionBox.layer.borderWidth = 1
        optionBox.layer.borderColor = borderGray.cgColor
        optionBox.clipsToBounds = true
        optionBox.translatesAutoresizingMaskIntoConstraints = false
        drop.addSubview(optionBox)

        var prevBtn: UIButton? = nil
        for (idx, (title, action)) in options.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(title, for: .normal)
            btn.setTitleColor(.label, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 15)
            btn.contentHorizontalAlignment = .left
            btn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
            btn.translatesAutoresizingMaskIntoConstraints = false
            let captured = action
            btn.addTarget(self, action: #selector(dummyAction), for: .touchUpInside)
            btn.tag = idx
            // Store action via closure using associated objects
            objc_setAssociatedObject(btn, &AssociatedKey.action, captured, .OBJC_ASSOCIATION_COPY_NONATOMIC)
            btn.addTarget(self, action: #selector(optionTapped(_:)), for: .touchUpInside)
            optionBox.addSubview(btn)

            // Separator above (except first)
            if let prev = prevBtn {
                let sep = UIView()
                sep.backgroundColor = UIColor.systemGray5
                sep.translatesAutoresizingMaskIntoConstraints = false
                optionBox.addSubview(sep)
                NSLayoutConstraint.activate([
                    sep.topAnchor.constraint(equalTo: prev.bottomAnchor),
                    sep.leadingAnchor.constraint(equalTo: optionBox.leadingAnchor),
                    sep.trailingAnchor.constraint(equalTo: optionBox.trailingAnchor),
                    sep.heightAnchor.constraint(equalToConstant: 1),
                    btn.topAnchor.constraint(equalTo: sep.bottomAnchor),
                ])
            } else {
                NSLayoutConstraint.activate([
                    btn.topAnchor.constraint(equalTo: optionBox.topAnchor),
                ])
            }

            NSLayoutConstraint.activate([
                btn.leadingAnchor.constraint(equalTo: optionBox.leadingAnchor),
                btn.trailingAnchor.constraint(equalTo: optionBox.trailingAnchor),
                btn.heightAnchor.constraint(equalToConstant: 48),
            ])
            prevBtn = btn
        }

        if let last = prevBtn {
            NSLayoutConstraint.activate([
                last.bottomAnchor.constraint(equalTo: optionBox.bottomAnchor),
            ])
        }

        let totalH = CGFloat(options.count) * 48 + CGFloat(max(0, options.count - 1)) * 1
        NSLayoutConstraint.activate([
            optionBox.topAnchor.constraint(equalTo: drop.topAnchor, constant: 4),
            optionBox.leadingAnchor.constraint(equalTo: drop.leadingAnchor, constant: 16),
            optionBox.trailingAnchor.constraint(equalTo: drop.trailingAnchor, constant: -16),
            optionBox.heightAnchor.constraint(equalToConstant: totalH),
            drop.heightAnchor.constraint(equalToConstant: totalH + 12),
        ])

        drop.isHidden = false
        currentDrop = drop

        // Rotate chevron up
        UIView.animate(withDuration: 0.2) {
            chevron.transform = CGAffineTransform(rotationAngle: .pi)
        }
        // Store chevron to reset later
        objc_setAssociatedObject(drop, &AssociatedKey.chevron, chevron, .OBJC_ASSOCIATION_ASSIGN)

        // Scroll to show the dropdown
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let dropFrame = drop.superview?.convert(drop.frame, to: self.scrollView) {
                self.scrollView.scrollRectToVisible(dropFrame, animated: true)
            }
        }
    }

    private func closeCurrent() {
        guard let drop = currentDrop else { return }
        drop.isHidden = true
        if let chevron = objc_getAssociatedObject(drop, &AssociatedKey.chevron) as? UIImageView {
            UIView.animate(withDuration: 0.2) {
                chevron.transform = .identity
            }
        }
        currentDrop = nil
    }

    @objc private func dummyAction() {}

    @objc private func optionTapped(_ sender: UIButton) {
        if let action = objc_getAssociatedObject(sender, &AssociatedKey.action) as? () -> Void {
            closeCurrent()
            action()
        }
    }

    // MARK: - Date picker inline

    private func showInlineDatePicker(in drop: UIView, chevron: UIImageView,
                                       current: String?, minDate: Date?,
                                       onSelect: @escaping (Date) -> Void) {
        if drop == currentDrop { closeCurrent(); return }
        closeCurrent()

        drop.subviews.forEach { $0.removeFromSuperview() }

        let picker = UIDatePicker()
        picker.datePickerMode = .date
        if #available(iOS 13.4, *) { picker.preferredDatePickerStyle = .wheels }
        if let minD = minDate { picker.minimumDate = minD }
        if let cur = current, let d = apiDateFormatter.date(from: cur) { picker.date = d }
        picker.translatesAutoresizingMaskIntoConstraints = false

        let doneBtn = UIButton(type: .system)
        doneBtn.setTitle("Done", for: .normal)
        doneBtn.setTitleColor(.white, for: .normal)
        doneBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        doneBtn.backgroundColor = teal
        doneBtn.layer.cornerRadius = 8
        doneBtn.translatesAutoresizingMaskIntoConstraints = false

        // Store picker and callback
        objc_setAssociatedObject(doneBtn, &AssociatedKey.picker, picker, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(doneBtn, &AssociatedKey.action, onSelect, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        doneBtn.addTarget(self, action: #selector(dateDoneTapped(_:)), for: .touchUpInside)

        drop.addSubview(picker)
        drop.addSubview(doneBtn)

        NSLayoutConstraint.activate([
            picker.topAnchor.constraint(equalTo: drop.topAnchor, constant: 8),
            picker.leadingAnchor.constraint(equalTo: drop.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: drop.trailingAnchor),

            doneBtn.topAnchor.constraint(equalTo: picker.bottomAnchor, constant: 8),
            doneBtn.leadingAnchor.constraint(equalTo: drop.leadingAnchor, constant: 16),
            doneBtn.trailingAnchor.constraint(equalTo: drop.trailingAnchor, constant: -16),
            doneBtn.heightAnchor.constraint(equalToConstant: 44),
            doneBtn.bottomAnchor.constraint(equalTo: drop.bottomAnchor, constant: -8),
        ])

        drop.isHidden = false
        currentDrop = drop

        UIView.animate(withDuration: 0.2) {
            chevron.transform = CGAffineTransform(rotationAngle: .pi)
        }
        objc_setAssociatedObject(drop, &AssociatedKey.chevron, chevron, .OBJC_ASSOCIATION_ASSIGN)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let dropFrame = drop.superview?.convert(drop.frame, to: self.scrollView) {
                self.scrollView.scrollRectToVisible(dropFrame, animated: true)
            }
        }
    }

    @objc private func dateDoneTapped(_ sender: UIButton) {
        guard let picker = objc_getAssociatedObject(sender, &AssociatedKey.picker) as? UIDatePicker,
              let onSelect = objc_getAssociatedObject(sender, &AssociatedKey.action) as? (Date) -> Void
        else { return }
        closeCurrent()
        onSelect(picker.date)
    }

    // MARK: - Apply filter to UI

    private func applyCurrentFilter() {
        setBox(btn: btnPath, box: boxPath, chevron: chevronPath, title: currentFilter.pathName, placeholder: "All Paths", enabled: true)
        setBox(btn: btnTrack, box: boxTrack, chevron: chevronTrack, title: currentFilter.trackName, placeholder: "All Tracks", enabled: currentFilter.pathId != nil)
        setBox(btn: btnDest, box: boxDest, chevron: chevronDest, title: currentFilter.destinationName, placeholder: "All Destinations", enabled: currentFilter.trackId != nil)
        setBox(btn: btnStatus, box: boxStatus, chevron: chevronStatus, title: currentFilter.status, placeholder: "All Status", enabled: true)
        setBox(btn: btnFrom, box: boxFrom, chevron: chevronFrom, title: currentFilter.from.map { formatDisplayDate($0) }, placeholder: "Select date", enabled: true)
        setBox(btn: btnTo, box: boxTo, chevron: chevronTo, title: currentFilter.to.map { formatDisplayDate($0) }, placeholder: "Select date", enabled: true)
    }

    private func setBox(btn: UIButton, box: UIView, chevron: UIImageView, title: String?, placeholder: String, enabled: Bool) {
        btn.setTitle(title ?? placeholder, for: .normal)
        btn.setTitleColor(title != nil ? .label : labelGray, for: .normal)
        btn.isEnabled = enabled
        box.alpha = enabled ? 1.0 : 0.45
        box.layer.borderColor = (title != nil ? teal : borderGray).cgColor
    }

    private func formatDisplayDate(_ s: String) -> String {
        guard let d = apiDateFormatter.date(from: s) else { return s }
        return displayDateFormatter.string(from: d)
    }

    // MARK: - Load data

    private func loadPaths() {
        APIClient.sharedInstance.request(method: .get, url: .paths, parameters: [:],
                                          needUserToken: true, responseType: PathsResponseModel.self,
                                          parameterEncoding: .url) { [weak self] r, _, _ in
            guard let self = self, let r = r, r.success else { return }
            self.paths = r.data
            if let pid = self.currentFilter.pathId { self.loadTracks(pathId: pid) }
        }
    }

    private func loadTracks(pathId: Int) {
        APIClient.sharedInstance.request(method: .get, url: .paths, parameters: [:],
                                          pathComponent: "/\(pathId)", needUserToken: true,
                                          responseType: PathDetailsResponse.self,
                                          parameterEncoding: .url) { [weak self] r, _, _ in
            guard let self = self, let r = r, r.success == true else { return }
            self.tracks = r.data?.tracks ?? []
            if let tid = self.currentFilter.trackId,
               let track = self.tracks.first(where: { $0.id == tid }) {
                self.destinations = track.destinations ?? []
            }
        }
    }

    // MARK: - Field tap actions

    @objc private func tappedPath() {
        var opts: [(String, () -> Void)] = [("All Paths", { [weak self] in
            guard let self = self else { return }
            self.currentFilter.pathId = nil; self.currentFilter.pathName = nil
            self.currentFilter.trackId = nil; self.currentFilter.trackName = nil
            self.currentFilter.destinationId = nil; self.currentFilter.destinationName = nil
            self.tracks = []; self.destinations = []
            self.setBox(btn: self.btnPath, box: self.boxPath, chevron: self.chevronPath, title: nil, placeholder: "All Paths", enabled: true)
            self.setBox(btn: self.btnTrack, box: self.boxTrack, chevron: self.chevronTrack, title: nil, placeholder: "All Tracks", enabled: false)
            self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: nil, placeholder: "All Destinations", enabled: false)
        })]
        for path in paths {
            opts.append((path.name, { [weak self] in
                guard let self = self else { return }
                self.currentFilter.pathId = path.id; self.currentFilter.pathName = path.name
                self.currentFilter.trackId = nil; self.currentFilter.trackName = nil
                self.currentFilter.destinationId = nil; self.currentFilter.destinationName = nil
                self.tracks = []; self.destinations = []
                self.setBox(btn: self.btnPath, box: self.boxPath, chevron: self.chevronPath, title: path.name, placeholder: "All Paths", enabled: true)
                self.setBox(btn: self.btnTrack, box: self.boxTrack, chevron: self.chevronTrack, title: nil, placeholder: "All Tracks", enabled: true)
                self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: nil, placeholder: "All Destinations", enabled: false)
                self.loadTracks(pathId: path.id)
            }))
        }
        showOptions(opts, in: dropPath, chevron: chevronPath)
    }

    @objc private func tappedTrack() {
        guard currentFilter.pathId != nil else { return }
        var opts: [(String, () -> Void)] = [("All Tracks", { [weak self] in
            guard let self = self else { return }
            self.currentFilter.trackId = nil; self.currentFilter.trackName = nil
            self.currentFilter.destinationId = nil; self.currentFilter.destinationName = nil
            self.destinations = []
            self.setBox(btn: self.btnTrack, box: self.boxTrack, chevron: self.chevronTrack, title: nil, placeholder: "All Tracks", enabled: true)
            self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: nil, placeholder: "All Destinations", enabled: false)
        })]
        for track in tracks {
            opts.append((track.name ?? "", { [weak self] in
                guard let self = self else { return }
                self.currentFilter.trackId = track.id; self.currentFilter.trackName = track.name
                self.currentFilter.destinationId = nil; self.currentFilter.destinationName = nil
                self.destinations = track.destinations ?? []
                self.setBox(btn: self.btnTrack, box: self.boxTrack, chevron: self.chevronTrack, title: track.name, placeholder: "All Tracks", enabled: true)
                self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: nil, placeholder: "All Destinations", enabled: !self.destinations.isEmpty)
            }))
        }
        showOptions(opts, in: dropTrack, chevron: chevronTrack)
    }

    @objc private func tappedDest() {
        guard currentFilter.trackId != nil else { return }
        var opts: [(String, () -> Void)] = [("All Destinations", { [weak self] in
            guard let self = self else { return }
            self.currentFilter.destinationId = nil; self.currentFilter.destinationName = nil
            self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: nil, placeholder: "All Destinations", enabled: !self.destinations.isEmpty)
        })]
        for dest in destinations {
            opts.append((dest.name ?? "", { [weak self] in
                guard let self = self else { return }
                self.currentFilter.destinationId = dest.id; self.currentFilter.destinationName = dest.name
                self.setBox(btn: self.btnDest, box: self.boxDest, chevron: self.chevronDest, title: dest.name, placeholder: "All Destinations", enabled: true)
            }))
        }
        showOptions(opts, in: dropDest, chevron: chevronDest)
    }

    @objc private func tappedStatus() {
        var opts: [(String, () -> Void)] = [("All Status", { [weak self] in
            guard let self = self else { return }
            self.currentFilter.status = nil
            self.setBox(btn: self.btnStatus, box: self.boxStatus, chevron: self.chevronStatus, title: nil, placeholder: "All Status", enabled: true)
        })]
        for s in statuses {
            opts.append((s, { [weak self] in
                guard let self = self else { return }
                self.currentFilter.status = s
                self.setBox(btn: self.btnStatus, box: self.boxStatus, chevron: self.chevronStatus, title: s, placeholder: "All Status", enabled: true)
            }))
        }
        showOptions(opts, in: dropStatus, chevron: chevronStatus)
    }

    @objc private func tappedFrom() {
        showInlineDatePicker(in: dropFrom, chevron: chevronFrom,
                              current: currentFilter.from, minDate: nil) { [weak self] date in
            guard let self = self else { return }
            let api = self.apiDateFormatter.string(from: date)
            let display = self.displayDateFormatter.string(from: date)
            self.currentFilter.from = api
            self.setBox(btn: self.btnFrom, box: self.boxFrom, chevron: self.chevronFrom, title: display, placeholder: "Select date", enabled: true)
            if let toStr = self.currentFilter.to, let toDate = self.apiDateFormatter.date(from: toStr), toDate < date {
                self.currentFilter.to = nil
                self.setBox(btn: self.btnTo, box: self.boxTo, chevron: self.chevronTo, title: nil, placeholder: "Select date", enabled: true)
            }
        }
    }

    @objc private func tappedTo() {
        let minDate = currentFilter.from.flatMap { apiDateFormatter.date(from: $0) }
        showInlineDatePicker(in: dropTo, chevron: chevronTo,
                              current: currentFilter.to, minDate: minDate) { [weak self] date in
            guard let self = self else { return }
            let api = self.apiDateFormatter.string(from: date)
            let display = self.displayDateFormatter.string(from: date)
            self.currentFilter.to = api
            self.setBox(btn: self.btnTo, box: self.boxTo, chevron: self.chevronTo, title: display, placeholder: "Select date", enabled: true)
        }
    }

    @objc private func tappedClear() {
        closeCurrent()
        delegate?.didApplyFilter(.empty)
        animateOut()
    }

    @objc private func tappedApply() {
        if let from = currentFilter.from, let to = currentFilter.to,
           let fromDate = apiDateFormatter.date(from: from),
           let toDate = apiDateFormatter.date(from: to),
           toDate < fromDate {
            let alert = UIAlertController(title: nil, message: "To date can't be before From date", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        delegate?.didApplyFilter(currentFilter)
        animateOut()
    }

    @objc private func tappedOverlay(_ gesture: UITapGestureRecognizer) {
        let loc = gesture.location(in: view)
        if !sheetView.frame.contains(loc) { animateOut() }
    }

    @objc private func tappedClose() { animateOut() }

    // MARK: - Animation

    private func animateIn() {
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0.5) {
            self.sheetView.transform = .identity
        }
    }

    private func animateOut() {
        UIView.animate(withDuration: 0.25) {
            self.sheetView.transform = CGAffineTransform(translationX: 0, y: UIScreen.main.bounds.height)
            self.view.backgroundColor = .clear
        } completion: { _ in self.dismiss(animated: false) }
    }
}

// MARK: - Associated object keys

private enum AssociatedKey {
    static var action = "action"
    static var picker = "picker"
    static var chevron = "chevron"
}
