//
//  EventsTblViewCell.swift
//  Gate Global
//

import UIKit

class EventsTblViewCell: UITableViewCell {

    @IBOutlet weak var viewColorDot: UIView!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblEventType: UILabel!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var lblDate: UILabel!
    @IBOutlet weak var lblTime: UILabel!
    @IBOutlet weak var lblScope: UILabel!
    @IBOutlet weak var viewCard: UIView!
    @IBOutlet weak var viewDivider: UIView!

    var onVoteClick: (() -> Void)?
    var onResultClick: (() -> Void)?
    var onDownloadClick: (() -> Void)?

    // Avatars row (between date row and divider)
    private let avatarsStack = UIStackView()
    private let lblAttachments = UILabel()
    private var avatarsRowAdded = false
    // Stored constraints to toggle based on whether avatars are present
    private var xibDividerConstraint: NSLayoutConstraint?
    private var avatarsTopConstraint: NSLayoutConstraint?
    private var avatarsDividerConstraint: NSLayoutConstraint?

    // Action buttons (right side of scope row)
    private let btnVoteResult = UIButton(type: .system)
    private let btnUsers = UIButton(type: .system)
    private let btnDownload = UIButton(type: .system)
    private var actionsAdded = false
    // Stored scope trailing constraint to toggle when no buttons visible
    private var scopeTrailingConstraint: NSLayoutConstraint?

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none

        // Card: corner radius + shadow (like Android Material card elevation)
        viewCard.layer.cornerRadius = 10
        viewCard.layer.masksToBounds = false   // must be false for shadow to show
        viewCard.layer.shadowColor = UIColor.black.cgColor
        viewCard.layer.shadowOffset = CGSize(width: 0, height: 2)
        viewCard.layer.shadowOpacity = 0.10
        viewCard.layer.shadowRadius = 4

        viewColorDot.layer.cornerRadius = 5
        viewColorDot.layer.masksToBounds = true
        lblEventType.layer.cornerRadius = 4
        lblEventType.layer.masksToBounds = true
        lblStatus.layer.cornerRadius = 4
        lblStatus.layer.masksToBounds = true
        lblTime.layer.cornerRadius = 4
        lblTime.layer.masksToBounds = true
        setupAvatarsRow()
        setupActionButtons()
    }

    // MARK: - Avatars row

    private func setupAvatarsRow() {
        guard !avatarsRowAdded else { return }
        avatarsRowAdded = true

        avatarsStack.axis = .horizontal
        avatarsStack.spacing = 10
        avatarsStack.alignment = .center
        avatarsStack.translatesAutoresizingMaskIntoConstraints = false
        viewCard.addSubview(avatarsStack)

        lblAttachments.font = UIFont.systemFont(ofSize: 12)
        lblAttachments.textColor = UIColor(red: 0.667, green: 0.667, blue: 0.667, alpha: 1)
        lblAttachments.isHidden = true

        // Store the XIB constraint (divider.top = date.bottom + 8) — toggled in configure()
        xibDividerConstraint = viewCard.constraints.first {
            ($0.firstItem as? UIView) === viewDivider && $0.firstAttribute == .top
        }

        // Create new constraints for when avatars are shown — activated in configure()
        avatarsTopConstraint = avatarsStack.topAnchor.constraint(equalTo: lblDate.bottomAnchor, constant: 10)
        avatarsDividerConstraint = viewDivider.topAnchor.constraint(equalTo: avatarsStack.bottomAnchor, constant: 10)

        // Leading is always fixed
        avatarsStack.leadingAnchor.constraint(equalTo: viewCard.leadingAnchor, constant: 12).isActive = true
    }

    private func populateAvatars(_ users: [EventCreatorItem]) {
        // Remove existing avatar views from stack
        avatarsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let show = users.prefix(3)
        show.enumerated().forEach { idx, user in
            let circle = makeAvatarCircle(initials(user.name))
            if idx > 0 {
                // Overlap like Android (-8dp)
                avatarsStack.setCustomSpacing(-8, after: avatarsStack.arrangedSubviews.last!)
            }
            avatarsStack.addArrangedSubview(circle)
        }
        if users.count > 3 {
            let more = makeAvatarCircle("+\(users.count - 3)")
            avatarsStack.setCustomSpacing(-8, after: avatarsStack.arrangedSubviews.last!)
            avatarsStack.addArrangedSubview(more)
        }

        // Attachment count with paperclip
        if !lblAttachments.isDescendant(of: avatarsStack) {
            avatarsStack.addArrangedSubview(lblAttachments)
        }
        avatarsStack.isHidden = false
    }

    private func makeAvatarCircle(_ text: String) -> UIView {
        let size: CGFloat = 26
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 9, weight: .medium)
        lbl.textColor = .white
        lbl.textAlignment = .center
        lbl.backgroundColor = tealColor
        lbl.layer.cornerRadius = size / 2
        lbl.layer.masksToBounds = true
        lbl.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            lbl.widthAnchor.constraint(equalToConstant: size),
            lbl.heightAnchor.constraint(equalToConstant: size),
        ])
        return lbl
    }

    private func initials(_ name: String?) -> String {
        (name ?? "").trimmingCharacters(in: .whitespaces)
            .components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            .prefix(2).compactMap { $0.first.map { String($0).uppercased() } }
            .joined()
    }

    // MARK: - Action buttons

    private func setupActionButtons() {
        guard !actionsAdded else { return }
        actionsAdded = true

        // Vote / Result — compact pill
        btnVoteResult.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        btnVoteResult.layer.cornerRadius = 15
        btnVoteResult.layer.masksToBounds = true
        btnVoteResult.contentEdgeInsets = UIEdgeInsets(top: 6, left: 14, bottom: 6, right: 14)
        btnVoteResult.addTarget(self, action: #selector(voteResultTapped), for: .touchUpInside)
        btnVoteResult.isHidden = true
        btnVoteResult.translatesAutoresizingMaskIntoConstraints = false

        // Users — 30×30 circle with people icon (shown for upcoming vote events)
        let usersImg = UIImage(systemName: "person.2")
        btnUsers.setImage(usersImg, for: .normal)
        btnUsers.tintColor = tealColor
        btnUsers.layer.cornerRadius = 15
        btnUsers.layer.masksToBounds = true
        btnUsers.layer.borderWidth = 1
        btnUsers.layer.borderColor = UIColor(red: 0.85, green: 0.85, blue: 0.85, alpha: 1).cgColor
        btnUsers.addTarget(self, action: #selector(usersTapped), for: .touchUpInside)
        btnUsers.isHidden = true
        btnUsers.translatesAutoresizingMaskIntoConstraints = false

        // Download — 30×30 circle with down-arrow icon
        let dlImg = UIImage(systemName: "arrow.down.circle")
        btnDownload.setImage(dlImg, for: .normal)
        btnDownload.tintColor = tealColor
        btnDownload.layer.cornerRadius = 15
        btnDownload.layer.masksToBounds = true
        btnDownload.layer.borderWidth = 1
        btnDownload.layer.borderColor = UIColor(red: 0.85, green: 0.85, blue: 0.85, alpha: 1).cgColor
        btnDownload.addTarget(self, action: #selector(downloadTapped), for: .touchUpInside)
        btnDownload.isHidden = true
        btnDownload.translatesAutoresizingMaskIntoConstraints = false

        viewCard.addSubview(btnVoteResult)
        viewCard.addSubview(btnUsers)
        viewCard.addSubview(btnDownload)

        NSLayoutConstraint.activate([
            btnDownload.trailingAnchor.constraint(equalTo: viewCard.trailingAnchor, constant: -12),
            btnDownload.centerYAnchor.constraint(equalTo: lblScope.centerYAnchor),
            btnDownload.widthAnchor.constraint(equalToConstant: 30),
            btnDownload.heightAnchor.constraint(equalToConstant: 30),

            btnUsers.trailingAnchor.constraint(equalTo: btnDownload.leadingAnchor, constant: -6),
            btnUsers.centerYAnchor.constraint(equalTo: lblScope.centerYAnchor),
            btnUsers.widthAnchor.constraint(equalToConstant: 30),
            btnUsers.heightAnchor.constraint(equalToConstant: 30),

            btnVoteResult.trailingAnchor.constraint(equalTo: btnUsers.leadingAnchor, constant: -6),
            btnVoteResult.centerYAnchor.constraint(equalTo: lblScope.centerYAnchor),
            btnVoteResult.heightAnchor.constraint(equalToConstant: 30),
        ])

        // Shrink scope label so it doesn't overlap buttons (stored to toggle when no buttons visible)
        viewCard.constraints.first {
            ($0.firstItem as? UIView) === lblScope && $0.firstAttribute == .trailing
                || ($0.secondItem as? UIView) === lblScope && $0.secondAttribute == .trailing
        }?.isActive = false
        let scopeConst = lblScope.trailingAnchor.constraint(lessThanOrEqualTo: btnVoteResult.leadingAnchor, constant: -8)
        scopeConst.isActive = true
        scopeTrailingConstraint = scopeConst
    }

    // MARK: - Configure

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    func configure(with event: EventItem) {
        lblTitle.text = event.title ?? ""

        // Color dot
        viewColorDot.backgroundColor = UIColor(hex: event.color ?? "") ?? tealColor

        // Event type chip
        let typeText = (event.eventType ?? "").capitalized
        lblEventType.text = " \(typeText) "
        lblEventType.backgroundColor = UIColor(red: 0.906, green: 0.906, blue: 0.906, alpha: 1)
        lblEventType.textColor = UIColor(red: 0.25, green: 0.25, blue: 0.25, alpha: 1) // dark grey like Android
        lblEventType.isHidden = typeText.isEmpty

        // Status chip
        let statusRaw = (event.status ?? "").lowercased()
        let statusText = statusRaw.replacingOccurrences(of: "_", with: " ").capitalized
        lblStatus.text = " \(statusText) "
        switch statusRaw {
        case "upcoming":
            lblStatus.backgroundColor = UIColor(red: 0.863, green: 0.925, blue: 0.961, alpha: 1) // #DCEBF5
            lblStatus.textColor = UIColor(red: 0.184, green: 0.416, blue: 0.561, alpha: 1)       // #2F6A8F
        case "completed":
            lblStatus.backgroundColor = UIColor(red: 0.867, green: 0.945, blue: 0.886, alpha: 1) // #DDF1E2
            lblStatus.textColor = UIColor(red: 0.180, green: 0.490, blue: 0.310, alpha: 1)       // #2E7D4F
        case "cancelled", "canceled":
            lblStatus.backgroundColor = UIColor(red: 0.973, green: 0.863, blue: 0.863, alpha: 1) // #F8DCDC
            lblStatus.textColor = UIColor(red: 0.702, green: 0.149, blue: 0.118, alpha: 1)       // #B3261E
        default:
            lblStatus.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
            lblStatus.textColor = UIColor.darkGray
        }
        lblStatus.isHidden = statusText.isEmpty

        // Date (formatted "Dec 07, 2026" or "Dec 07, 2026 – Dec 11, 2026")
        lblDate.text = formatDateRange(event.dueDate)

        // Time (formatted "7:30 AM - 3:30 PM" or "All Day")
        if event.dueDate?.isAllDay == true {
            lblTime.text = " All Day "
            lblTime.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
            lblTime.textColor = .black
            lblTime.isHidden = false
        } else {
            let timeStr = formatTimeRange(event.dueDate)
            if timeStr.isEmpty {
                lblTime.isHidden = true
            } else {
                lblTime.text = " \(timeStr) "
                lblTime.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
                lblTime.textColor = .black
                lblTime.isHidden = false
            }
        }

        // Scope chip (dark teal filled pill, matches Android bg_step_scope_chip)
        var scopeParts: [String] = []
        if let path = event.scope?.path?.name { scopeParts.append(path) }
        if let track = event.scope?.track?.name { scopeParts.append(track) }
        if let dest = event.scope?.destination?.name { scopeParts.append(dest) }
        if scopeParts.isEmpty {
            lblScope.isHidden = true
        } else {
            lblScope.text = " \(scopeParts.joined(separator: " › ")) "
            lblScope.backgroundColor = tealColor   // #537387 — matches Android colorLabel
            lblScope.textColor = .white
            lblScope.layer.cornerRadius = 4
            lblScope.layer.masksToBounds = true
            lblScope.isHidden = false
        }

        // Avatars + attachment count
        let users = event.assignedUsers ?? []
        populateAvatars(users)
        let attachCount = event.attachments?.count ?? 0
        if attachCount > 0 {
            let config = UIImage.SymbolConfiguration(pointSize: 11, weight: .regular)
            let clipImg = UIImage(systemName: "paperclip", withConfiguration: config)?
                .withTintColor(UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1), renderingMode: .alwaysOriginal)
            let imgAttach = NSTextAttachment()
            imgAttach.image = clipImg
            imgAttach.bounds = CGRect(x: 0, y: -2, width: 12, height: 12)
            let str = NSMutableAttributedString(attachment: imgAttach)
            str.append(NSAttributedString(string: " \(attachCount)", attributes: [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1),
            ]))
            lblAttachments.attributedText = str
            lblAttachments.isHidden = false
        } else {
            lblAttachments.isHidden = true
        }

        // Toggle constraints: when no avatars, restore original XIB spacing (date→divider = 8pt)
        // When avatars shown, insert avatarsStack between date and divider
        let showAvatarRow = !users.isEmpty || attachCount > 0
        if showAvatarRow {
            xibDividerConstraint?.isActive = false
            avatarsTopConstraint?.isActive = true
            avatarsDividerConstraint?.isActive = true
            avatarsStack.isHidden = false
        } else {
            avatarsDividerConstraint?.isActive = false
            avatarsTopConstraint?.isActive = false
            xibDividerConstraint?.isActive = true
            avatarsStack.isHidden = true
        }

        // Action buttons
        let isVote = (event.eventType ?? "").lowercased() == "vote"
        let isUpcoming = statusRaw == "upcoming"
        let showResult = isVote && (event.result?.isPublished == true || !isUpcoming)
        let hasAttachments = attachCount > 0

        if isVote {
            btnVoteResult.isHidden = false
            if showResult {
                btnVoteResult.setTitle("Result", for: .normal)
                btnVoteResult.backgroundColor = tealColor
                btnVoteResult.setTitleColor(.white, for: .normal)
                btnUsers.isHidden = true
            } else {
                btnVoteResult.setTitle("Vote", for: .normal)
                btnVoteResult.backgroundColor = tealColor
                btnVoteResult.setTitleColor(.white, for: .normal)
                btnUsers.isHidden = false
            }
        } else {
            btnVoteResult.isHidden = true
            btnUsers.isHidden = true
        }

        btnDownload.isHidden = !hasAttachments

        // Allow scope chip to use full width when no action buttons are visible
        let anyButtonVisible = isVote || hasAttachments
        scopeTrailingConstraint?.isActive = anyButtonVisible
    }

    // MARK: - Date / Time formatting (matches Android EventCardUi)

    private func formatDateRange(_ due: EventDueDate?) -> String {
        guard let due = due else { return "" }
        let start: String
        let end: String
        if let iso = due.startsAt, !iso.isEmpty {
            start = formatISO(iso, to: "MMM dd, yyyy") ?? formatDate(due.startDate)
            end = due.endsAt.flatMap { formatISO($0, to: "MMM dd, yyyy") } ?? formatDate(due.endDate)
        } else {
            start = formatDate(due.startDate)
            end = formatDate(due.endDate)
        }
        guard !start.isEmpty else { return "" }
        if end.isEmpty || end == start { return start }
        return "\(start) – \(end)"
    }

    private func formatTimeRange(_ due: EventDueDate?) -> String {
        guard let due = due else { return "" }
        let start: String
        let end: String
        if let iso = due.startsAt, !iso.isEmpty {
            start = formatISO(iso, to: "h:mm a") ?? formatClock(due.startTime)
            end = due.endsAt.flatMap { formatISO($0, to: "h:mm a") } ?? formatClock(due.endTime)
        } else {
            start = formatClock(due.startTime)
            end = formatClock(due.endTime)
        }
        if start.isEmpty && end.isEmpty { return "" }
        if end.isEmpty { return start }
        return "\(start) - \(end)"
    }

    private func formatDate(_ raw: String?) -> String {
        guard let raw = raw, !raw.isEmpty else { return "" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "yyyy-MM-dd"
        guard let date = f.date(from: raw) else { return raw }
        f.dateFormat = "MMM dd, yyyy"
        return f.string(from: date)
    }

    private func formatClock(_ raw: String?) -> String {
        guard let raw = raw, !raw.isEmpty else { return "" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "HH:mm"
        guard let date = f.date(from: raw) else { return raw }
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }

    private func formatISO(_ iso: String, to pattern: String) -> String? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXX"
        guard let date = f.date(from: iso) else { return nil }
        let out = DateFormatter()
        out.dateFormat = pattern
        return out.string(from: date)
    }

    // MARK: - Actions

    @objc private func voteResultTapped() {
        if btnVoteResult.title(for: .normal) == "Result" {
            onResultClick?()
        } else {
            onVoteClick?()
        }
    }

    @objc private func usersTapped() {
        onResultClick?()
    }

    @objc private func downloadTapped() {
        onDownloadClick?()
    }

    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
}

// MARK: - UIColor hex extension
private extension UIColor {
    convenience init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        guard !h.isEmpty, Scanner(string: h).scanHexInt64(&rgb) else { return nil }
        self.init(red: CGFloat((rgb & 0xFF0000) >> 16) / 255,
                  green: CGFloat((rgb & 0x00FF00) >> 8) / 255,
                  blue: CGFloat(rgb & 0x0000FF) / 255, alpha: 1)
    }
}
