//
//  MyStepsTblViewCell.swift
//  Gate Global
//

import UIKit

class MyStepsTblViewCell: UITableViewCell {

    @IBOutlet weak var lblStepName: UILabel!
    @IBOutlet weak var tvDescription: UITextView!
    @IBOutlet weak var lblDueDate: UILabel!
    @IBOutlet weak var viewAttachment: UIView!
    @IBOutlet weak var lblAttachmentName: UILabel!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var btnStatus: UIButton!
    @IBOutlet weak var lblPathName: UILabel!
    @IBOutlet weak var imgUser1: UIImageView!
    @IBOutlet weak var imgUser2: UIImageView!
    @IBOutlet weak var lblAssignedUsers: UILabel!

    // Returns the selected API status value (e.g. "in_progress")
    var onStatusSelected: ((String) -> Void)?

    private let statusDropDown = DropDown()

    override func awakeFromNib() {
        super.awakeFromNib()
        tvDescription.isUserInteractionEnabled = false
        tvDescription.isScrollEnabled = false
        btnStatus.addTarget(self, action: #selector(statusButtonTapped), for: .touchUpInside)
        setupDropDown()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    private func setupDropDown() {
        statusDropDown.anchorView = btnStatus
        statusDropDown.dataSource = StepStatusOption.all.map { $0.label }
        statusDropDown.width = 160
        statusDropDown.direction = .bottom
        statusDropDown.bottomOffset = CGPoint(x: 0, y: btnStatus.bounds.height)
        statusDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self else { return }
            let option = StepStatusOption.all[index]
            self.lblStatus.text = option.label
            self.onStatusSelected?(option.apiValue)
        }
    }

    @objc private func statusButtonTapped() {
        statusDropDown.show()
    }

    func configure(with step: StepItem) {
        lblStepName.text = step.name ?? ""
        tvDescription.text = step.description ?? ""
        lblDueDate.text = step.formattedDueDate
        lblStatus.text = step.statusLabel
        lblPathName.text = step.steppable?.name ?? ""

        let attachment = step.attachments?.first
        let attachmentName = attachment?.displayName ?? ""
        viewAttachment.isHidden = attachmentName.isEmpty
        lblAttachmentName.text = attachmentName

        let users = step.assignedUsers ?? []
        let shown = Array(users.prefix(2))
        lblAssignedUsers.text = shown.map {
            $0.name?.components(separatedBy: " ").first ?? ""
        }.joined(separator: ", ")
        imgUser1.isHidden = shown.isEmpty
        imgUser2.isHidden = shown.count < 2
    }
}
