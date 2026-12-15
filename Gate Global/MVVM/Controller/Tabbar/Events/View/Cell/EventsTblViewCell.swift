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
    var onDeleteClick: (() -> Void)?
    var onMeetingLinkClick: (() -> Void)?

    // Avatars row (between date row and divider)
    private let avatarsStack = UIStackView()
    private let lblAttachments = UILabel()
    private let lblMeetingLink = UILabel()
    private var avatarsRowAdded = false
    // Stored constraints to toggle based on whether avatars are present
    private var xibDividerConstraint: NSLayoutConstraint?
    private var avatarsTopConstraint: NSLayoutConstraint?
    private var avatarsDividerConstraint: NSLayoutConstraint?

    // Scope chips row (replaces single lblScope)
    private let scopeChipsStack = UIStackView()

    // Action buttons (right side of scope row) — inside a stack so hidden views collapse
    private let actionsStack = UIStackView()
    private let btnVoteResult = UIButton(type: .system)
    private let btnUsers = UIButton(type: .system)
    private let btnDownload = UIButton(type: .system)
    private let btnDelete = UIButton(type: .system)
    private var actionsAdded = false

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        // Android Material card: white background, rounded corners, subtle elevation shadow
        viewCard.backgroundColor = .white
        viewCard.layer.cornerRadius = 10
        viewCard.layer.masksToBounds = false
        viewCard.layer.shadowColor = UIColor.black.cgColor
        viewCard.layer.shadowOffset = CGSize(width: 0, height: 2)
        viewCard.layer.shadowOpacity = 0.08
        viewCard.layer.shadowRadius = 4

        viewColorDot.layer.cornerRadius = 5
        viewColorDot.layer.masksToBounds = true

        // Chips — tight content hugging so background fits text only
        // Also add min height so vertical padding matches Android paddingVertical="2dp"
        // Corner radii match Android drawables:
        //   bg_event_chip_gray (type, time) = 8dp
        //   bg_event_status_chip (status)   = 12dp
        let chipRadii: [(UILabel?, CGFloat)] = [
            (lblEventType, 8), (lblStatus, 12), (lblTime, 8), (lblScope, 4)
        ]
        for (chip, radius) in chipRadii {
            chip?.layer.cornerRadius = radius
            chip?.layer.masksToBounds = true
            chip?.setContentHuggingPriority(.required, for: .horizontal)
            chip?.setContentCompressionResistancePriority(.required, for: .horizontal)
            chip?.heightAnchor.constraint(greaterThanOrEqualToConstant: 22).isActive = true
        }

        // Remove fixed-width XIB constraints on chip labels so they shrink to content
        for c in (viewCard?.constraints ?? []) {
            let targets: [UIView?] = [lblEventType, lblStatus, lblTime]
            if targets.contains(where: { $0 === (c.firstItem as? UIView) }) && c.firstAttribute == .width && c.secondItem == nil {
                c.isActive = false
            }
        }

        // Increase top + bottom padding around scope row so 30pt buttons aren't clipped
        for c in (viewCard?.constraints ?? []) {
            // evc-c17: lblScope.top = viewDivider.bottom + 6 → increase to 15
            if (c.firstItem as? UIView) === lblScope && c.firstAttribute == .top
                && (c.secondItem as? UIView) === viewDivider {
                c.constant = max(c.constant, 15)
            }
            // evc-c20: viewCard.bottom = lblScope.bottom + 8 → increase to 15
            let isBottom = (c.firstItem as? UIView) === viewCard && (c.secondItem as? UIView) === lblScope && c.firstAttribute == .bottom
            let isBottom2 = (c.secondItem as? UIView) === viewCard && (c.firstItem as? UIView) === lblScope && c.secondAttribute == .bottom
            if isBottom || isBottom2 { c.constant = max(abs(c.constant), 15) }
        }
        // Disable clip so shadow + action buttons don't get masked
        contentView.clipsToBounds = false

        // Hide the single XIB scope label — replaced by per-level chips stack
        lblScope.isHidden = true

        setupAvatarsRow()
        setupActionButtons()
        setupScopeChips()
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

        // Leading is always fixed; min height so meeting link has a Y anchor even with no avatars
        avatarsStack.leadingAnchor.constraint(equalTo: viewCard.leadingAnchor, constant: 12).isActive = true
        avatarsStack.heightAnchor.constraint(greaterThanOrEqualToConstant: 26).isActive = true

        // Meeting link (right side of same row, Android tvEventLink)
        lblMeetingLink.font = UIFont.systemFont(ofSize: 12)
        lblMeetingLink.textColor = tealColor
        lblMeetingLink.isHidden = true
        lblMeetingLink.isUserInteractionEnabled = true
        lblMeetingLink.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(meetingLinkTapped)))
        lblMeetingLink.translatesAutoresizingMaskIntoConstraints = false
        viewCard.addSubview(lblMeetingLink)
        NSLayoutConstraint.activate([
            lblMeetingLink.trailingAnchor.constraint(equalTo: viewCard.trailingAnchor, constant: -12),
            lblMeetingLink.centerYAnchor.constraint(equalTo: avatarsStack.centerYAnchor),
        ])
    }

    // MARK: - Scope chips

    private func setupScopeChips() {
        scopeChipsStack.axis = .horizontal
        scopeChipsStack.spacing = 4
        scopeChipsStack.alignment = .center
        scopeChipsStack.translatesAutoresizingMaskIntoConstraints = false
        viewCard.addSubview(scopeChipsStack)
        NSLayoutConstraint.activate([
            scopeChipsStack.leadingAnchor.constraint(equalTo: viewCard.leadingAnchor, constant: 12),
            scopeChipsStack.centerYAnchor.constraint(equalTo: lblScope.centerYAnchor),
            scopeChipsStack.trailingAnchor.constraint(lessThanOrEqualTo: actionsStack.leadingAnchor, constant: -8),
        ])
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

        // Attachment count with Android ic_paperclip icon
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
        // Android bg_event_avatar: solid colorPrimary + 1.5dp white stroke
        lbl.layer.borderWidth = 1.5
        lbl.layer.borderColor = UIColor.white.cgColor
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
        btnVoteResult.widthAnchor.constraint(greaterThanOrEqualToConstant: 60).isActive = true
        btnVoteResult.heightAnchor.constraint(equalToConstant: 30).isActive = true

        // Users — 30×30 circle with Android ic_event_users icon
        btnUsers.setImage(UIImage(named: "ic_event_users"), for: .normal)
        btnUsers.imageView?.contentMode = .scaleAspectFit
        btnUsers.imageEdgeInsets = UIEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        styleCircleButton(btnUsers)
        btnUsers.addTarget(self, action: #selector(usersTapped), for: .touchUpInside)
        btnUsers.isHidden = true

        // Download — 30×30 circle with teal border + Android ic_event_download icon
        btnDownload.setImage(UIImage(named: "ic_event_download"), for: .normal)
        btnDownload.imageView?.contentMode = .scaleAspectFit
        btnDownload.imageEdgeInsets = UIEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        styleCircleButton(btnDownload, borderColor: UIColor(red: 0.604, green: 0.663, blue: 0.702, alpha: 1))
        btnDownload.addTarget(self, action: #selector(downloadTapped), for: .touchUpInside)
        btnDownload.isHidden = true

        // Delete — 30×30 circle with same gray border as download + Android ic_event_delete icon
        btnDelete.setImage(UIImage(named: "ic_event_delete"), for: .normal)
        btnDelete.imageView?.contentMode = .scaleAspectFit
        btnDelete.imageEdgeInsets = UIEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        styleCircleButton(btnDelete)
        btnDelete.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
        btnDelete.isHidden = true

        // Stack: hidden views auto-collapse so right margin stays correct
        actionsStack.axis = .horizontal
        actionsStack.spacing = 6
        actionsStack.alignment = .center
        actionsStack.translatesAutoresizingMaskIntoConstraints = false
        actionsStack.addArrangedSubview(btnVoteResult)
        actionsStack.addArrangedSubview(btnUsers)
        actionsStack.addArrangedSubview(btnDownload)
        actionsStack.addArrangedSubview(btnDelete)
        viewCard.addSubview(actionsStack)

        NSLayoutConstraint.activate([
            actionsStack.trailingAnchor.constraint(equalTo: viewCard.trailingAnchor, constant: -12),
            actionsStack.centerYAnchor.constraint(equalTo: lblScope.centerYAnchor),
        ])

        // Keep scope label from overlapping the stack
        viewCard.constraints.first {
            ($0.firstItem as? UIView) === lblScope && $0.firstAttribute == .trailing
                || ($0.secondItem as? UIView) === lblScope && $0.secondAttribute == .trailing
        }?.isActive = false
        lblScope.trailingAnchor.constraint(lessThanOrEqualTo: actionsStack.leadingAnchor, constant: -8).isActive = true
    }

    private func styleCircleButton(_ btn: UIButton, borderColor: UIColor = UIColor(red: 0.604, green: 0.663, blue: 0.702, alpha: 1)) {
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.backgroundColor = .white
        btn.layer.cornerRadius = 15
        btn.layer.masksToBounds = true
        btn.layer.borderWidth = 1
        btn.layer.borderColor = borderColor.cgColor
        btn.widthAnchor.constraint(equalToConstant: 30).isActive = true
        btn.heightAnchor.constraint(equalToConstant: 30).isActive = true
    }

    // MARK: - Configure

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    func configure(with event: EventItem) {
        viewDivider.backgroundColor = UIColor(red: 0.878, green: 0.878, blue: 0.878, alpha: 1) // #E0E0E0
        lblTitle.text = event.title ?? ""

        // Color dot
        viewColorDot.backgroundColor = UIColor(hex: event.color ?? "") ?? tealColor

        // Event type chip (Android bg_event_chip_gray = #EEF0F2, 8dp corners)
        let typeText = event.eventType ?? ""
        lblEventType.text = "  \(typeText)  "
        lblEventType.font = UIFont.systemFont(ofSize: 11)
        lblEventType.backgroundColor = UIColor(hex: "EEF0F2") ?? UIColor(red: 0.933, green: 0.941, blue: 0.949, alpha: 1)
        lblEventType.textColor = UIColor(red: 0.25, green: 0.25, blue: 0.25, alpha: 1)
        lblEventType.isHidden = typeText.isEmpty

        // Status chip
        let statusRaw = (event.status ?? "").lowercased()
        let statusText = statusRaw.replacingOccurrences(of: "_", with: " ").capitalized
        lblStatus.font = UIFont.systemFont(ofSize: 11)
        lblStatus.text = "  \(statusText)  "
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
        lblTime.font = UIFont.systemFont(ofSize: 11)
        if event.dueDate?.isAllDay == true {
            lblTime.text = "  All Day  "
            lblTime.backgroundColor = UIColor(hex: "EEF0F2") ?? UIColor(red: 0.933, green: 0.941, blue: 0.949, alpha: 1)
            lblTime.textColor = .black
            lblTime.isHidden = false
        } else {
            let timeStr = formatTimeRange(event.dueDate)
            if timeStr.isEmpty {
                lblTime.isHidden = true
            } else {
                lblTime.text = "  \(timeStr)  "
                lblTime.backgroundColor = UIColor(hex: "EEF0F2") ?? UIColor(red: 0.933, green: 0.941, blue: 0.949, alpha: 1)
                lblTime.textColor = .black
                lblTime.isHidden = false
            }
        }

        // Scope chips — one chip per level matching Android colors
        // Path: #537387 teal / white, Track: #BFDFC4 green / #2E7D4F, Dest: #F2D668 yellow / #5F5321
        scopeChipsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let pathBg: UIColor = UIColor(hex: "537387") ?? tealColor
        let trackBg: UIColor = UIColor(hex: "BFDFC4") ?? .lightGray
        let trackFg: UIColor = UIColor(hex: "2E7D4F") ?? .darkGray
        let destBg: UIColor = UIColor(hex: "F2D668") ?? .yellow
        let destFg: UIColor = UIColor(hex: "5F5321") ?? .darkGray
        let pathName = event.scope?.path?.name ?? ""
        let trackName = event.scope?.track?.name ?? ""
        let destName = event.scope?.destination?.name ?? ""
        let scopeChipData: [(String, UIColor, UIColor)] = [
            (pathName, pathBg, .white),
            (trackName, trackBg, trackFg),
            (destName, destBg, destFg),
        ].filter { !$0.0.isEmpty }
        for (i, (name, bg, fg)) in scopeChipData.enumerated() {
            if i > 0 {
                let arrow = UILabel()
                arrow.text = "›"
                arrow.font = UIFont.systemFont(ofSize: 12)
                arrow.textColor = UIColor(red: 0.667, green: 0.667, blue: 0.667, alpha: 1)
                scopeChipsStack.addArrangedSubview(arrow)
            }
            let chip = UILabel()
            chip.text = "  \(name)  "
            chip.font = UIFont.systemFont(ofSize: 11, weight: .medium)
            chip.textColor = fg
            chip.backgroundColor = bg
            chip.layer.cornerRadius = 4
            chip.layer.masksToBounds = true
            chip.heightAnchor.constraint(greaterThanOrEqualToConstant: 20).isActive = true
            scopeChipsStack.addArrangedSubview(chip)
        }
        scopeChipsStack.isHidden = scopeChipData.isEmpty

        // Avatars + attachment count
        let users = event.assignedUsers ?? []
        populateAvatars(users)
        let attachCount = event.attachments?.count ?? 0
        let grayHint = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1) // colorGrayHint
        if attachCount > 0 {
            let clipImg = UIImage(named: "ic_paperclip")?
                .withTintColor(grayHint, renderingMode: .alwaysOriginal)
            let imgAttach = NSTextAttachment()
            imgAttach.image = clipImg
            imgAttach.bounds = CGRect(x: 0, y: -2, width: 12, height: 12)
            let str = NSMutableAttributedString(attachment: imgAttach)
            str.append(NSAttributedString(string: " \(attachCount)", attributes: [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: grayHint,
            ]))
            lblAttachments.attributedText = str
            lblAttachments.isHidden = false
        } else {
            lblAttachments.isHidden = true
        }

        // Meeting link (right side of avatars row, Android tvEventLink)
        let meetingLink = event.meeting?.link?.trimmingCharacters(in: .whitespaces) ?? ""
        if !meetingLink.isEmpty {
            let config = UIImage.SymbolConfiguration(pointSize: 11, weight: .regular)
            let linkImg = UIImage(systemName: "link", withConfiguration: config)?
                .withTintColor(tealColor, renderingMode: .alwaysOriginal)
            let attach = NSTextAttachment()
            attach.image = linkImg
            attach.bounds = CGRect(x: 0, y: -2, width: 13, height: 13)
            let str = NSMutableAttributedString(attachment: attach)
            str.append(NSAttributedString(string: "  Meeting Link", attributes: [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: tealColor,
            ]))
            lblMeetingLink.attributedText = str
            lblMeetingLink.isHidden = false
        } else {
            lblMeetingLink.isHidden = true
        }

        // Toggle constraints: when no avatars, restore original XIB spacing (date→divider = 8pt)
        // When avatars shown, insert avatarsStack between date and divider
        let showAvatarRow = !users.isEmpty || attachCount > 0 || !meetingLink.isEmpty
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

        // Download shown when event has attachments (Android: hasFiles)
        let hasFiles = (event.attachments?.count ?? 0) > 0
        btnDownload.isHidden = !hasFiles

        // Delete only shown for the creator (Android: canDelete = creator.id == currentUser.id)
        let currentUserId = GGUtilites.getCurrentUser()?.id
        let canDelete = event.creator?.id != nil && event.creator?.id == currentUserId
        btnDelete.isHidden = !canDelete
    }

    // MARK: - Date / Time formatting (matches Android EventCardUi)

    private func formatDateRange(_ due: EventDueDate?) -> String {
        guard let due = due else { return "" }
        let start: String
        let end: String
        if due.isAllDay == true {
            // All-day: skip ISO timestamps (endsAt = next-day midnight, would inflate range).
            // Use date fields directly — same as Android which skips startsAt/endsAt for isAllDay.
            start = formatDate(due.startDate)
            end = formatDate(due.endDate)
        } else if let iso = due.startsAt, !iso.isEmpty {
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

    @objc private func meetingLinkTapped() {
        onMeetingLinkClick?()
    }

    @objc private func downloadTapped() {
        onDownloadClick?()
    }

    @objc private func deleteTapped() {
        onDeleteClick?()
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
