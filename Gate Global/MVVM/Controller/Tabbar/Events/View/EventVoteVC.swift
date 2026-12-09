//
//  EventVoteVC.swift
//  Gate Global
//
//  Matches Android EventVoteActivity — shows the signed-in user's ballot for a Vote event.
//

import UIKit

class EventVoteVC: UIViewController {

    // MARK: - Data
    private let ballot: EventBallot

    /// Selected option ids per question (questionId → Set<optionId>).
    private var picked: [Int: Set<Int>] = [:]
    /// Option row views per question (questionId → [(optionId, view)]).
    private var optionViews: [Int: [(Int, UIView, UIButton)]] = [:]

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0) }
    private var screenBg: UIColor { UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) }
    private var cardBg: UIColor { .white }

    // MARK: - UI
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblHeaderTitle = UILabel()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let btnSubmit = UIButton(type: .system)

    // MARK: - Init
    init(ballot: EventBallot) {
        self.ballot = ballot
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
        setupSubmitButton()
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

        lblHeaderTitle.text = "Ballot"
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
        // Title card
        let titleCard = makeCard()
        let titleStack = UIStackView()
        titleStack.axis = .vertical
        titleStack.spacing = 6
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleCard.addSubview(titleStack)
        NSLayoutConstraint.activate([
            titleStack.topAnchor.constraint(equalTo: titleCard.topAnchor, constant: 14),
            titleStack.leadingAnchor.constraint(equalTo: titleCard.leadingAnchor, constant: 14),
            titleStack.trailingAnchor.constraint(equalTo: titleCard.trailingAnchor, constant: -14),
            titleStack.bottomAnchor.constraint(equalTo: titleCard.bottomAnchor, constant: -14),
        ])

        let lblTitle = makeLabel(ballot.title ?? "", font: .systemFont(ofSize: 16, weight: .semibold), color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
        lblTitle.numberOfLines = 0
        titleStack.addArrangedSubview(lblTitle)

        let open = ballot.voting?.state?.lowercased() == "open"
        let start = formatISO(ballot.voting?.startsAt)
        let end = formatISO(ballot.voting?.endsAt)
        let windowText: String
        if open {
            windowText = "Voting open: \(start) – \(end)"
        } else {
            windowText = "Voting closed: \(start) – \(end)"
        }
        let lblWindow = makeLabel(windowText, font: .systemFont(ofSize: 12), color: .gray)
        lblWindow.numberOfLines = 0
        titleStack.addArrangedSubview(lblWindow)

        if let desc = ballot.description, !desc.isEmpty {
            let lblDesc = makeLabel(desc, font: .systemFont(ofSize: 13), color: UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1))
            lblDesc.numberOfLines = 0
            titleStack.addArrangedSubview(lblDesc)
        }

        contentStack.addArrangedSubview(titleCard)

        // Banner: already voted or voting closed
        if ballot.hasVoted {
            let votedAt = formatISO(ballot.myVote?.votedAt)
            let bannerMsg = open
                ? "Your vote has been recorded on \(votedAt). Results will be shared after the voting window closes."
                : "Your vote was recorded on \(votedAt). The voting window is now closed."
            contentStack.addArrangedSubview(makeBanner(title: "Vote Recorded", message: bannerMsg, color: UIColor(red: 0.2, green: 0.6, blue: 0.3, alpha: 1)))
        } else if !ballot.canVote {
            contentStack.addArrangedSubview(makeBanner(title: "Voting Closed", message: "The voting window for this event has ended.", color: UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1)))
        }

        // Questions
        let questions = ballot.questions ?? []
        let mine = buildMyVoteMap()
        questions.enumerated().forEach { idx, q in
            addQuestion(q, index: idx + 1, total: questions.count, mine: mine[q.id ?? -1] ?? [], open: open)
        }

        // Footer email note (only after voting, while still open)
        if ballot.hasVoted && open {
            let lblFooter = makeLabel("A confirmation will be sent to your registered email.", font: .italicSystemFont(ofSize: 12), color: .gray)
            lblFooter.numberOfLines = 0
            contentStack.addArrangedSubview(lblFooter)
        }
    }

    private func buildMyVoteMap() -> [Int: [Int]] {
        var map: [Int: [Int]] = [:]
        ballot.myVote?.answers?.forEach { answer in
            if let optionId = answer.optionId {
                map[answer.questionId, default: []].append(optionId)
            }
        }
        return map
    }

    private func addQuestion(_ q: EventQuestion, index: Int, total: Int, mine: [Int], open: Bool) {
        let card = makeCard()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
        ])

        // Question index
        let headerRow = UIStackView()
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center

        let lblIndex = makeLabel("Question \(index) of \(total)", font: .systemFont(ofSize: 11), color: .gray)
        headerRow.addArrangedSubview(lblIndex)

        if ballot.hasVoted {
            let chip = makePill("Locked", bg: UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1), text: .darkGray)
            headerRow.addArrangedSubview(chip)
        }
        headerRow.addArrangedSubview(UIView()) // spacer
        stack.addArrangedSubview(headerRow)

        // Question text
        let lblQ = makeLabel(q.question ?? "", font: .systemFont(ofSize: 14, weight: .medium), color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
        lblQ.numberOfLines = 0
        stack.addArrangedSubview(lblQ)

        // Options container (rounded box)
        let optionsContainer = UIView()
        optionsContainer.backgroundColor = UIColor(red: 0.97, green: 0.97, blue: 0.97, alpha: 1)
        optionsContainer.layer.cornerRadius = 8
        optionsContainer.layer.masksToBounds = true
        optionsContainer.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(optionsContainer)

        let optStack = UIStackView()
        optStack.axis = .vertical
        optStack.spacing = 0
        optStack.translatesAutoresizingMaskIntoConstraints = false
        optionsContainer.addSubview(optStack)
        NSLayoutConstraint.activate([
            optStack.topAnchor.constraint(equalTo: optionsContainer.topAnchor),
            optStack.leadingAnchor.constraint(equalTo: optionsContainer.leadingAnchor),
            optStack.trailingAnchor.constraint(equalTo: optionsContainer.trailingAnchor),
            optStack.bottomAnchor.constraint(equalTo: optionsContainer.bottomAnchor),
        ])

        var rows: [(Int, UIView, UIButton)] = []
        let options = q.options ?? []

        options.enumerated().forEach { optIdx, opt in
            if optIdx > 0 {
                let sep = UIView()
                sep.backgroundColor = UIColor(red: 0.88, green: 0.88, blue: 0.88, alpha: 1)
                sep.translatesAutoresizingMaskIntoConstraints = false
                optStack.addArrangedSubview(sep)
                sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
            }

            let optId = opt.id ?? optIdx
            let isChosen = mine.contains(optId)

            let rowView = UIView()
            rowView.translatesAutoresizingMaskIntoConstraints = false
            rowView.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true

            let indicator = UIButton(type: .system)
            indicator.translatesAutoresizingMaskIntoConstraints = false
            indicator.isUserInteractionEnabled = false

            indicator.setImage(UIImage(systemName: q.allowMultiple ? "square" : "circle"), for: .normal)
            indicator.setImage(UIImage(systemName: q.allowMultiple ? "checkmark.square.fill" : "circle.fill"), for: .selected)
            indicator.isSelected = isChosen
            indicator.tintColor = isChosen ? tealColor : UIColor.lightGray

            let lblOption = makeLabel(opt.label ?? "", font: isChosen ? .systemFont(ofSize: 13, weight: .semibold) : .systemFont(ofSize: 13), color: UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1))
            lblOption.numberOfLines = 0
            lblOption.translatesAutoresizingMaskIntoConstraints = false

            rowView.addSubview(indicator)
            rowView.addSubview(lblOption)

            NSLayoutConstraint.activate([
                indicator.leadingAnchor.constraint(equalTo: rowView.leadingAnchor, constant: 12),
                indicator.centerYAnchor.constraint(equalTo: rowView.centerYAnchor),
                indicator.widthAnchor.constraint(equalToConstant: 22),
                indicator.heightAnchor.constraint(equalToConstant: 22),
                lblOption.leadingAnchor.constraint(equalTo: indicator.trailingAnchor, constant: 10),
                lblOption.trailingAnchor.constraint(equalTo: rowView.trailingAnchor, constant: -12),
                lblOption.topAnchor.constraint(equalTo: rowView.topAnchor, constant: 12),
                lblOption.bottomAnchor.constraint(equalTo: rowView.bottomAnchor, constant: -12),
            ])

            if isChosen {
                rowView.backgroundColor = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 0.08)
            }

            // "Your Vote" label for locked view
            if ballot.hasVoted && isChosen {
                let lblYours = makeLabel("Your vote", font: .systemFont(ofSize: 10), color: tealColor)
                lblYours.translatesAutoresizingMaskIntoConstraints = false
                rowView.addSubview(lblYours)
                NSLayoutConstraint.activate([
                    lblYours.trailingAnchor.constraint(equalTo: rowView.trailingAnchor, constant: -12),
                    lblYours.centerYAnchor.constraint(equalTo: rowView.centerYAnchor),
                ])
            }

            optStack.addArrangedSubview(rowView)
            rows.append((optId, rowView, indicator))

            // Tap gesture for voting (only when canVote)
            if ballot.canVote {
                let tap = UITapGestureRecognizer(target: self, action: #selector(optionTapped(_:)))
                tap.name = "\(q.id ?? 0)_\(optId)"
                rowView.addGestureRecognizer(tap)
            }
        }

        optionViews[q.id ?? 0] = rows
        stack.addArrangedSubview(optionsContainer)

        // Note after voted + open
        let openState = ballot.voting?.state?.lowercased() == "open"
        if ballot.hasVoted && openState {
            let noteText = "Results will be shared after the voting window closes on \(formatISO(ballot.voting?.endsAt))."
            let lblNote = makeLabel(noteText, font: .italicSystemFont(ofSize: 11), color: .gray)
            lblNote.numberOfLines = 0
            stack.addArrangedSubview(lblNote)
        }

        contentStack.addArrangedSubview(card)
    }

    private func setupSubmitButton() {
        guard ballot.canVote else { return }

        btnSubmit.setTitle("Submit Vote", for: .normal)
        btnSubmit.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        btnSubmit.setTitleColor(UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1), for: .normal)
        btnSubmit.backgroundColor = goldColor
        btnSubmit.layer.cornerRadius = 10
        btnSubmit.translatesAutoresizingMaskIntoConstraints = false
        btnSubmit.addTarget(self, action: #selector(tappedSubmit), for: .touchUpInside)
        view.addSubview(btnSubmit)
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
        ])

        if ballot.canVote {
            NSLayoutConstraint.activate([
                scrollView.bottomAnchor.constraint(equalTo: btnSubmit.topAnchor, constant: -10),
                btnSubmit.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 15),
                btnSubmit.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -15),
                btnSubmit.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -15),
                btnSubmit.heightAnchor.constraint(equalToConstant: 48),
            ])
        } else {
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor).isActive = true
        }
    }

    // MARK: - Actions

    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func optionTapped(_ gesture: UITapGestureRecognizer) {
        guard let name = gesture.name else { return }
        let parts = name.split(separator: "_").compactMap { Int($0) }
        guard parts.count == 2 else { return }
        let (qId, optId) = (parts[0], parts[1])

        let question = ballot.questions?.first { $0.id == qId }
        let allowMultiple = question?.allowMultiple ?? false

        var set = picked[qId] ?? []
        if allowMultiple {
            if !set.insert(optId).inserted { set.remove(optId) }
        } else {
            set = [optId]
        }
        picked[qId] = set

        // Refresh indicators
        optionViews[qId]?.forEach { (oId, rowView, indicator) in
            let isSelected = set.contains(oId)
            indicator.isSelected = isSelected
            indicator.tintColor = isSelected ? tealColor : UIColor.lightGray
            rowView.backgroundColor = isSelected ? UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 0.08) : .clear
        }
    }

    @objc private func tappedSubmit() {
        let questions = ballot.questions ?? []
        let unanswered = questions.filter { q in picked[q.id ?? 0].isNullOrEmpty }
        if !unanswered.isEmpty {
            showAlert("Please answer all questions before submitting.")
            return
        }
        // Cast-vote endpoint not yet connected — notify user
        showAlert("Vote submission will be connected to the API shortly.")
    }

    // MARK: - Helpers

    private func makeCard() -> UIView {
        let v = UIView()
        v.backgroundColor = cardBg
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

    private func makePill(_ text: String, bg: UIColor, text textColor: UIColor) -> UIView {
        let container = UIView()
        container.backgroundColor = bg
        container.layer.cornerRadius = 4
        container.layer.masksToBounds = true
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 10)
        lbl.textColor = textColor
        lbl.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(lbl)
        NSLayoutConstraint.activate([
            lbl.topAnchor.constraint(equalTo: container.topAnchor, constant: 3),
            lbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 6),
            lbl.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -6),
            lbl.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -3),
        ])
        return container
    }

    private func makeBanner(title: String, message: String, color: UIColor) -> UIView {
        let banner = UIView()
        banner.backgroundColor = color.withAlphaComponent(0.1)
        banner.layer.cornerRadius = 8
        banner.layer.borderWidth = 1
        banner.layer.borderColor = color.cgColor

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        banner.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: banner.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: banner.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: banner.bottomAnchor, constant: -10),
        ])

        let lblTitle = makeLabel(title, font: .systemFont(ofSize: 13, weight: .semibold), color: color)
        let lblMsg = makeLabel(message, font: .systemFont(ofSize: 12), color: color.withAlphaComponent(0.85))
        lblMsg.numberOfLines = 0
        stack.addArrangedSubview(lblTitle)
        stack.addArrangedSubview(lblMsg)
        return banner
    }

    private func showAlert(_ msg: String) {
        let alert = UIAlertController(title: nil, message: msg, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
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
        // Try without fractional seconds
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

private extension Optional where Wrapped == Set<Int> {
    var isNullOrEmpty: Bool { self == nil || self!.isEmpty }
}
