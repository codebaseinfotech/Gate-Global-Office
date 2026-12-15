//
//  PathsTblViewCell.swift
//  Gate Global
//
//  Created by iMac on 06/11/25.
//

import UIKit

class PathsTblViewCell: UITableViewCell {
    
    @IBOutlet weak var lblPathName: UILabel!
    @IBOutlet weak var lblCompanyName: UILabel!
    @IBOutlet weak var lblName: UILabel!
    @IBOutlet weak var lblNumber: UILabel!
    @IBOutlet weak var lblEmail: UILabel!
    @IBOutlet weak var lblAddress: UILabel!
    @IBOutlet weak var imgBillboardUser: UIImageView!
    @IBOutlet weak var lblBillboardUserName: UILabel!
    

    override func awakeFromNib() {
        super.awakeFromNib()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    func configure(with path: PathModel) {
        lblPathName.text = path.name
        lblCompanyName.text = "Company Name: \(path.pathType.capitalized)"
        lblName.text = path.creator.name
        lblEmail.text = path.creator.email
        lblNumber.text = "\(path.membersCount) Member\(path.membersCount == 1 ? "" : "s")"
        lblAddress.text = path.description ?? ""
        lblBillboardUserName.text = path.creator.name
    }
}
