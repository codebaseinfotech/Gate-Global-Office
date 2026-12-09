//
//  EventResultVC.swift
//  Gate Global
//
//  Matches Android EventResultActivity — shows vote results for a Vote event.
//

import UIKit

class EventResultVC: UIViewController {

    // MARK: - Data
    private let detail: EventDetail

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }

    // MARK: - UI
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblHeaderTitle = UILabel()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // MARK: - Init
    init(detail: EventDetail) {
        self.detail = detail
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = screenBg
        setupHeader()
        setupScrollView()
        populateContent()
        setupConstraints()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: - Setup

    private func setupHeader() {
        headerView.backgroundColor = tealColor
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        btnBack.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        btnBack.tintColor = .white
        btnBack.addTarget(self, action: #selector(tappedBack), for: .touchUpInside)
        btnBack.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(btnBack)

        lblHeaderTitle.text = "Vote Results"
        lblHeaderTitle.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        lblHeaderTitle.textColor = .white
        lblHeaderTitle.textAlignment = .center
        lblHeaderTitle.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(lblHeaderTitle)

        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 15),
            btnBack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            btnBack.widthAnchor.constraint(equalToConstant: 36),
            btnBack.heightAnchor.constraint(equalToConstant: 36),

            lblHeaderTitle.centerXAnchor.constraint(equalTo: headerView.centerXAnchor),
            lblHeaderTitle.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
        ])
    }

    private func setupScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 15),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -15),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -30),
        ])
    }

    private func populateContent() {
        guard detail.canViewResults, let result = detail.result else {
            let lblNoAccess = makeLabel("You don't have access to view the results for this event.", font: .systemFont(ofSize: 14), color: .gray)
            lblNoAccess.numberOfLines = 0
            lblNoAccess.textAlignment = .center
            contentStack.addArrangedSubview(lblNoAccess)
            return
        }

        // Summary card
        let summaryCard = makeCard()
        let summaryStack = UIStackView()
        summaryStack.axis = .vertical
        summaryStack.spacing = 12
        summaryStack.translatesAutoresizingMaskIntoConstraints = false
        summaryCard.addSubview(summaryStack)
        NSLayoutConstraint.activate([
            summaryStack.topAnchor.constraint(equalTo: summaryCard.topAnchor, constant: 14),
            summaryStack.leadingAnchor.constraint(equalTo: summaryCard.leadingAnchor, constant: 14),
            summaryStack.trailingAnchor.constraint(equalTo: summaryCard.trailingAnchor, constant: -14),
            summaryStack.bottomAnchor.constraint(equalTo: summaryCard.bottomAnchor, constant: -14),
        ])

        // Title + state row
        let titleRow = UIStackView()
        titleRow.axis = .horizontal
        titleRow.spacing = 10
        titleRow.alignment = .center

        let lblTitle = makeLabel(detail.title ?? "Vote Results", font: .systemFont(ofSize: 16, weight: .semibold), color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
        lblTitle.numberOfLines = 0
        titleRow.addArrangedSubview(lblTitle)

        let isOpen = (detail.votingState ?? "").lowercased() == "open"
        let stateChip = makeChip(isOpen ? "Open" : "Completed",
                                  bg: isOpen ? UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 0.15) : UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1),
                                  textColor: isOpen ? UIColor(red: 0.1, green: 0.6, blue: 0.3, alpha: 1) : UIColor.darkGray)
        titleRow.addArrangedSubview(stateChip)
        summaryStack.addArrangedSubview(titleRow)

        // Closes / closed date
        if let endsAt = detail.dueDate?.endsAt, !endsAt.isEmpty {
            let formattedEnd = formatISO(endsAt)
            let closesText = isOpen ? "Closes: \(formattedEnd)" : "Closed: \(formattedEnd)"
            summaryStack.addArrangedSubview(makeLabel(closesText, font: .systemFont(ofSize: 12), color: .gray))
        }

        // Stats row: Voted / Pending / Asked
        let statsRow = UIStackView()
        statsRow.axis = .horizontal
        statsRow.distribution = .fillEqually
        statsRow.spacing = 12

        let summary = result.summary
        statsRow.addArrangedSubview(makeStatBox(value: "\(summary?.voted ?? 0)", label: "Voted", color: tealColor))
        statsRow.addArrangedSubview(makeStatBox(value: "\(summary?.pending ?? 0)", label: "Pending", color: UIColor(red: 0.9, green: 0.5, blue: 0.1, alpha: 1)))
        statsRow.addArrangedSubview(makeStatBox(value: "\(summary?.invited ?? 0)", label: "Asked", color: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)))
        summaryStack.addArrangedSubview(statsRow)
        contentStack.addArrangedSubview(summaryCard)

        // Questions
        result.questions?.forEach { q in
            addQuestionResult(q)
        }
    }

    private func addQuestionResult(_ q: EventResultQuestion) {
        let card = makeCard()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
        ])

        // Question text + ballot count
        let headerRow = UIStackView()
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .top

        let lblQuestion = makeLabel(q.question ?? "", font: .systemFont(ofSize: 14, weight: .medium), color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
        lblQuestion.numberOfLines = 0
        headerRow.addArrangedSubview(lblQuestion)

        let ballotCount = q.ballots
        let lblBallots = makeLabel("\(ballotCount) vote\(ballotCount == 1 ? "" : "s")", font: .systemFont(ofSize: 11), color: .gray)
        lblBallots.setContentHuggingPriority(.required, for: .horizontal)
        headerRow.addArrangedSubview(lblBallots)
        stack.addArrangedSubview(headerRow)

        // Options with progress bars
        let topCount = q.options?.map { $0.count }.max() ?? 0
        q.options?.forEach { opt in
            addOptionResult(opt, topCount: topCount, in: stack)
        }

        contentStack.addArrangedSubview(card)
    }

    private func addOptionResult(_ opt: EventResultOption, topCount: Int, in stack: UIStackView) {
        let isWinner = topCount > 0 && opt.count == topCount
        let optStack = UIStackView()
        optStack.axis = .vertical
        optStack.spacing = 4

        // Label row
        let labelRow = UIStackView()
        labelRow.axis = .horizontal
        labelRow.spacing = 6
        labelRow.alignment = .center

        if isWinner {
            let checkmark = makeLabel("✅", font: .systemFont(ofSize: 12), color: .clear)
            labelRow.addArrangedSubview(checkmark)
        }

        let font: UIFont = isWinner ? .systemFont(ofSize: 13, weight: .semibold) : .systemFont(ofSize: 13)
        let lblOption = makeLabel(opt.label ?? "", font: font, color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
        lblOption.numberOfLines = 0
        labelRow.addArrangedSubview(lblOption)
        labelRow.addArrangedSubview(UIView()) // spacer

        let voteText = "\(opt.count) vote\(opt.count == 1 ? "" : "s") · \(opt.percent)%"
        let lblShare = makeLabel(voteText, font: font, color: isWinner ? tealColor : .gray)
        lblShare.setContentHuggingPriority(.required, for: .horizontal)
        labelRow.addArrangedSubview(lblShare)
        optStack.addArrangedSubview(labelRow)

        // Progress bar
        let progressBg = UIView()
        progressBg.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
        progressBg.layer.cornerRadius = 4
        progressBg.translatesAutoresizingMaskIntoConstraints = false
        progressBg.heightAnchor.constraint(equalToConstant: 8).isActive = true

        let progressFill = UIView()
        progressFill.backgroundColor = isWinner ? tealColor : UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 0.5)
        progressFill.layer.cornerRadius = 4
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressBg.addSubview(progressFill)

        let pct = max(0, min(100, opt.percent))
        NSLayoutConstraint.activate([
            progressFill.leadingAnchor.constraint(equalTo: progressBg.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressBg.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressBg.bottomAnchor),
            progressFill.widthAnchor.constraint(equalTo: progressBg.widthAnchor, multiplier: CGFloat(pct) / 100.0),
        ])

        optStack.addArrangedSubview(progressBg)

        // Write-in answers
        if let writeIns = opt.writeInAnswers, !writeIns.isEmpty {
            let lblWriteIn = makeLabel("Write-ins: \(writeIns.joined(separator: ", "))", font: .italicSystemFont(ofSize: 11), color: .gray)
            lblWriteIn.numberOfLines = 0
            optStack.addArrangedSubview(lblWriteIn)
        }

        stack.addArrangedSubview(optStack)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 55),

            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    // MARK: - Actions

    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }

    // MARK: - Helpers

    private func makeCard() -> UIView {
        let v = UIView()
        v.backgroundColor = .white
        v.layer.cornerRadius = 10
        v.layer.shadowColor = UIColor.black.cgColor
        v.layer.shadowOpacity = 0.06
        v.layer.shadowOffset = CGSize(width: 0, height: 2)
        v.layer.shadowRadius = 4
        return v
    }

    private func makeLabel(_ text: String, font: UIFont, color: UIColor) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = font
        l.textColor = color
        return l
    }

    private func makeChip(_ text: String, bg: UIColor, textColor: UIColor) -> UIView {
        let container = UIView()
        container.backgroundColor = bg
        container.layer.cornerRadius = 5
        container.layer.masksToBounds = true
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 11)
        lbl.textColor = textColor
        lbl.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(lbl)
        NSLayoutConstraint.activate([
            lbl.topAnchor.constraint(equalTo: container.topAnchor, constant: 3),
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 8),
            lbl.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -8),
            lbl.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -3),
        ])
        return container
    }

    private func makeStatBox(value: String, label: String, color: UIColor) -> UIView {
        let box = UIView()
        box.backgroundColor = color.withAlphaComponent(0.08)
        box.layer.cornerRadius = 8
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -10),
        ])
        let lblValue = makeLabel(value, font: .systemFont(ofSize: 20, weight: .bold), color: color)
        let lblLabel = makeLabel(label, font: .systemFont(ofSize: 11), color: color.withAlphaComponent(0.8))
        stack.addArrangedSubview(lblValue)
        stack.addArrangedSubview(lblLabel)
        return box
    }

    private func formatISO(_ iso: String?) -> String {
        guard let iso = iso, !iso.isEmpty else { return "" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: iso) {
            let display = DateFormatter()
            display.dateFormat = "dd MMM yyyy, hh:mm a"
            return display.string(from: date)
        }
        let formatter2 = ISO8601DateFormatter()
        formatter2.formatOptions = [.withInternetDateTime]
        if let date = formatter2.date(from: iso) {
            let display = DateFormatter()
            display.dateFormat = "dd MMM yyyy, hh:mm a"
            return display.string(from: date)
        }
        return iso
    }
}
