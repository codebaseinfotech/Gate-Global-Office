//
//  UpcomingEventsCollectionViewCell.swift
//  Gate Global
//
//  Created by iMac on 04/11/25.
//

import UIKit

class UpcomingEventsCollectionViewCell: UICollectionViewCell {

    // Lazily created overlay label — used only if the XIB has no title label already.
    private lazy var overlayTitleLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        l.textColor = UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1)
        l.numberOfLines = 2
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    private lazy var overlayDateLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 10)
        l.textColor = .gray
        l.textAlignment = .center
        l.numberOfLines = 1
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    private var overlayAdded = false

    override func awakeFromNib() {
        super.awakeFromNib()
    }

    func configure(with event: EventItem) {
        // Try to populate existing XIB labels first (find by position/order).
        let existingLabels = allLabels(in: contentView)
        if existingLabels.count >= 1 {
            existingLabels[0].text = event.title ?? ""
        }
        if existingLabels.count >= 2 {
            existingLabels[1].text = event.dueDate?.startDate ?? ""
        }
        // If no labels exist in XIB, add the overlay.
        if existingLabels.isEmpty {
            addOverlayIfNeeded()
            overlayTitleLabel.text = event.title ?? ""
            overlayDateLabel.text = event.dueDate?.startDate ?? ""
        }
        // Color dot: use color tag from event
        if let hex = event.color, !hex.isEmpty {
            backgroundColor = UIColor(hex: hex)?.withAlphaComponent(0.12)
        }
    }

    private func addOverlayIfNeeded() {
        guard !overlayAdded else { return }
        overlayAdded = true
        contentView.addSubview(overlayTitleLabel)
        contentView.addSubview(overlayDateLabel)
        NSLayoutConstraint.activate([
            overlayTitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            overlayTitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            overlayTitleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            overlayDateLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            overlayDateLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            overlayDateLabel.topAnchor.constraint(equalTo: overlayTitleLabel.bottomAnchor, constant: 4),
        ])
    }

    private func allLabels(in view: UIView) -> [UILabel] {
        var labels: [UILabel] = []
        for sub in view.subviews {
            if let lbl = sub as? UILabel { labels.append(lbl) }
            labels += allLabels(in: sub)
        }
        return labels
    }
}

private extension UIColor {
    convenience init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        guard Scanner(string: h).scanHexInt64(&rgb) else { return nil }
        self.init(red: CGFloat((rgb >> 16) & 0xFF)/255,
                  green: CGFloat((rgb >> 8) & 0xFF)/255,
                  blue: CGFloat(rgb & 0xFF)/255, alpha: 1)
    }
}
