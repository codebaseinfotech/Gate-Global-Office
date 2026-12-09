//
//  PathActivitiesCollectionViewCell.swift
//  Gate Global
//
//  Created by iMac on 06/11/25.
//

import UIKit

class PathActivitiesCollectionViewCell: UICollectionViewCell {

    private lazy var overlayNameLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        l.textColor = UIColor(red: 0.149, green: 0.149, blue: 0.149, alpha: 1)
        l.numberOfLines = 2
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    private lazy var overlayTypeLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 11)
        l.textColor = .gray
        l.numberOfLines = 1
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    private lazy var overlayMembersLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 10)
        l.textColor = .gray
        l.numberOfLines = 1
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()
    private var overlayAdded = false

    override func awakeFromNib() {
        super.awakeFromNib()
    }

    func configure(with path: PathModel) {
        let existingLabels = allLabels(in: contentView)
        if existingLabels.count >= 1 { existingLabels[0].text = path.name }
        if existingLabels.count >= 2 { existingLabels[1].text = path.pathType.capitalized }
        if existingLabels.count >= 3 {
            existingLabels[2].text = "\(path.membersCount) member\(path.membersCount == 1 ? "" : "s")"
        }
        if existingLabels.isEmpty {
            addOverlayIfNeeded()
            overlayNameLabel.text = path.name
            overlayTypeLabel.text = path.pathType.capitalized
            overlayMembersLabel.text = "\(path.membersCount) member\(path.membersCount == 1 ? "" : "s")"
        }
    }

    private func addOverlayIfNeeded() {
        guard !overlayAdded else { return }
        overlayAdded = true
        contentView.addSubview(overlayNameLabel)
        contentView.addSubview(overlayTypeLabel)
        contentView.addSubview(overlayMembersLabel)
        NSLayoutConstraint.activate([
            overlayNameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            overlayNameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            overlayNameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            overlayTypeLabel.topAnchor.constraint(equalTo: overlayNameLabel.bottomAnchor, constant: 4),
            overlayTypeLabel.leadingAnchor.constraint(equalTo: overlayNameLabel.leadingAnchor),
            overlayTypeLabel.trailingAnchor.constraint(equalTo: overlayNameLabel.trailingAnchor),
            overlayMembersLabel.topAnchor.constraint(equalTo: overlayTypeLabel.bottomAnchor, constant: 4),
            overlayMembersLabel.leadingAnchor.constraint(equalTo: overlayNameLabel.leadingAnchor),
            overlayMembersLabel.trailingAnchor.constraint(equalTo: overlayNameLabel.trailingAnchor),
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
