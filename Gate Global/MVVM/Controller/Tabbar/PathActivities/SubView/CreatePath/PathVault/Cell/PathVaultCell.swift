//
//  PathVaultCell.swift
//  Gate Global
//
//  Created on 06/05/26.
//

import UIKit

protocol PathVaultCellDelegate: AnyObject {
    func pathVaultCell(_ cell: PathVaultCell, didToggleExpansionFor item: PathVaultItem)
    func pathVaultCell(_ cell: PathVaultCell, didTapMoreFor item: PathVaultItem)
    func pathVaultCell(_ cell: PathVaultCell, didDoubleTapFor item: PathVaultItem)
}

class PathVaultCell: UITableViewCell {

    @IBOutlet weak var viewContainer: UIView!
    @IBOutlet weak var imgChevron: UIImageView!
    @IBOutlet weak var imgIcon: UIImageView!
    @IBOutlet weak var lblName: UILabel!
    @IBOutlet weak var lblAuthor: UILabel!
    @IBOutlet weak var viewStatusDot: UIView!
    @IBOutlet weak var lblTypeLabel: UILabel!
    @IBOutlet weak var leadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var chevronWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var btnMore: UIButton!
    @IBOutlet weak var viewColorDot: UIView!

    weak var delegate: PathVaultCellDelegate?
    private var item: PathVaultItem?

    private let indentationOffset: CGFloat = 24
    private let baseLeading: CGFloat = 0

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
        addTapGesture()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    private func setupUI() {
        selectionStyle = .none
        imgChevron.image = UIImage(systemName: "chevron.down")
        imgChevron.tintColor = .darkGray
        viewStatusDot.layer.cornerRadius = 4

        // Setup color dot
        viewColorDot?.layer.cornerRadius = 4
        viewColorDot?.clipsToBounds = true

        // Setup more button
        btnMore?.setImage(UIImage(systemName: "ellipsis"), for: .normal)
        btnMore?.tintColor = .darkGray
        btnMore?.addTarget(self, action: #selector(handleMoreTap), for: .touchUpInside)
    }

    private func addTapGesture() {
        // Single tap for expand/collapse
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        viewContainer.addGestureRecognizer(tap)
        viewContainer.isUserInteractionEnabled = true

        // Double tap for folder navigation mode
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        viewContainer.addGestureRecognizer(doubleTap)

        // Single tap should wait for double tap to fail
        tap.require(toFail: doubleTap)
    }

    @objc private func handleTap() {
        guard let item = item, item.hasChildren else { return }
        delegate?.pathVaultCell(self, didToggleExpansionFor: item)
    }

    @objc private func handleDoubleTap() {
        guard let item = item, item.type == .folder else { return }
        delegate?.pathVaultCell(self, didDoubleTapFor: item)
    }

    @objc private func handleMoreTap() {
        guard let item = item else { return }
        delegate?.pathVaultCell(self, didTapMoreFor: item)
    }

    func configure(with item: PathVaultItem) {
        self.item = item

        // Configure indentation based on level
        leadingConstraint.constant = baseLeading + (CGFloat(item.level) * indentationOffset)

        // Handle section header type
        if item.isSectionHeader {
            configureSectionHeader(item)
            return
        }

        // Handle "No items" type
        if item.type == .noItems {
            configureNoItems(item)
            return
        }

        // Configure name
        lblName.text = item.name
        lblName.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        lblName.textColor = .black

        // Configure chevron visibility
        if item.hasChildren {
            imgChevron.isHidden = false
            chevronWidthConstraint.constant = 20
            updateChevronRotation(expanded: item.isExpanded, animated: false)
        } else {
            imgChevron.isHidden = true
            chevronWidthConstraint.constant = 0
        }

        // Configure icon
        if let icon = item.type.icon {
            imgIcon.isHidden = false
            imgIcon.image = icon
            // Use custom folder color from colorTagHex if available
            if item.type == .folder {
                if let colorTagColor = item.colorTagColor {
                    imgIcon.tintColor = colorTagColor
                } else {
                    imgIcon.tintColor = item.folderColor.color
                }
            } else {
                imgIcon.tintColor = item.type.tintColor
            }
        } else {
            imgIcon.isHidden = true
        }

        // Configure based on item type - matching Android layout
        if item.type == .folder {
            // FOLDER: Show color dot + "Folder" label
            lblAuthor.isHidden = true

            // Show color dot for folder
            if let colorTagColor = item.colorTagColor {
                viewColorDot?.isHidden = false
                viewColorDot?.backgroundColor = colorTagColor
            } else {
                viewColorDot?.isHidden = false
                viewColorDot?.backgroundColor = .systemGreen
            }

            // Show "Folder" type label
            lblTypeLabel.isHidden = false
            lblTypeLabel.text = "Folder"
            lblTypeLabel.textColor = .darkGray

        } else if item.isSection {
            // TRACK/DESTINATION VAULT section
            lblAuthor.isHidden = true
            viewColorDot?.isHidden = true
            lblTypeLabel.isHidden = false
            lblTypeLabel.text = item.typeLabel
            lblTypeLabel.textColor = .systemGray

        } else {
            // FILE/IMAGE/PDF/DOCUMENT: Show "By Author • File Type" format
            viewColorDot?.isHidden = true
            lblTypeLabel.isHidden = true

            if let author = item.author {
                lblAuthor.isHidden = false
                if let fileTypeLabel = item.fileTypeLabel {
                    lblAuthor.text = "By \(author) • \(fileTypeLabel)"
                } else {
                    lblAuthor.text = "By \(author)"
                }
            } else if let fileTypeLabel = item.fileTypeLabel {
                lblAuthor.isHidden = false
                lblAuthor.text = fileTypeLabel
            } else {
                lblAuthor.isHidden = true
            }
        }

        // Hide old status dot (we use viewColorDot now)
        viewStatusDot.isHidden = true

        // Show more button for folders and files
        if item.type == .folder || item.type == .file || item.type == .image || item.type == .pdf || item.type == .document {
            btnMore?.isHidden = false
        } else {
            btnMore?.isHidden = true
        }

        // Configure background for sections
        if item.isSection {
            viewContainer.backgroundColor = UIColor(red: 0.9, green: 0.95, blue: 1.0, alpha: 1.0)
        } else {
            viewContainer.backgroundColor = .white
        }
    }

    private func configureSectionHeader(_ item: PathVaultItem) {
        lblName.text = item.name
        lblName.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        lblName.textColor = .darkGray

        imgChevron.isHidden = true
        chevronWidthConstraint.constant = 0
        imgIcon.isHidden = true
        lblAuthor.isHidden = true
        viewStatusDot.isHidden = true
        lblTypeLabel.isHidden = true
        viewContainer.backgroundColor = .white
        btnMore?.isHidden = true
        viewColorDot?.isHidden = true
    }

    private func configureNoItems(_ item: PathVaultItem) {
        lblName.text = "No items"
        lblName.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        lblName.textColor = .systemGray

        imgChevron.isHidden = true
        chevronWidthConstraint.constant = 0
        imgIcon.isHidden = false
        imgIcon.image = UIImage(systemName: "folder.fill")
        imgIcon.tintColor = .systemGray
        lblAuthor.isHidden = true
        viewStatusDot.isHidden = true
        lblTypeLabel.isHidden = true
        viewContainer.backgroundColor = .white
        btnMore?.isHidden = true
        viewColorDot?.isHidden = true
    }

    func updateChevronRotation(expanded: Bool, animated: Bool) {
        let angle: CGFloat = expanded ? 0 : -.pi / 2
        if animated {
            UIView.animate(withDuration: 0.25) {
                self.imgChevron.transform = CGAffineTransform(rotationAngle: angle)
            }
        } else {
            imgChevron.transform = CGAffineTransform(rotationAngle: angle)
        }
    }
}
