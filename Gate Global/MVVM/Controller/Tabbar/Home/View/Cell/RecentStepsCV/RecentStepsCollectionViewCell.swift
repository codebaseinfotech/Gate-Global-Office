//
//  RecentStepsCollectionViewCell.swift
//  Gate Global
//
//  Created by iMac on 04/11/25.
//

import UIKit

class RecentStepsCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var lblStepName: UILabel!
    @IBOutlet weak var txtViwqDes: UITextView!
    @IBOutlet weak var lblDueDate: UILabel!
    @IBOutlet weak var lblPath: UILabel!
    @IBOutlet weak var imgUser1: UIImageView!
    @IBOutlet weak var imgUser2: UIImageView!
    @IBOutlet weak var lblAssignedUsers: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
    }

    func configure(with step: StepItem) {
        lblStepName.text = step.name ?? ""
        txtViwqDes.text = step.description ?? ""
        lblPath.text = step.steppable?.name ?? ""

        if let dueAt = step.dueAt, !dueAt.isEmpty {
            lblDueDate.text = formatDue(dueAt)
        } else {
            lblDueDate.text = ""
        }

        let users = step.assignedUsers ?? []
        imgUser2?.isHidden = users.count < 2
        let names = users.prefix(2).compactMap { $0.name }.joined(separator: ", ")
        lblAssignedUsers?.text = names
    }

    private func formatDue(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: iso)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: iso)
        }
        guard let d = date else { return iso }
        let display = DateFormatter()
        display.dateFormat = "d MMM yy"
        return display.string(from: d)
    }

    @IBAction func clickedAttachment(_ sender: Any) {}
    @IBAction func clickedStatusUpdate(_ sender: Any) {}
    
    
}
