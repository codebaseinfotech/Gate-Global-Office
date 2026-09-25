//
//  DeleteFolderPopUpVC.swift
//  Gate Global
//
//  Created on 01/07/26.
//

import UIKit

class DeleteFolderPopUpVC: UIViewController {

    @IBOutlet weak var lblTitle: UILabel!

    var folderName: String = ""
    var folderId: Int = 0
    var clickedDelete: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()

        let fullText = "Are you sure you want to delete \"\(folderName)\"? This action cannot be undone."

        let attributedString = NSMutableAttributedString(
            string: fullText,
            attributes: [
                .font: UIFont.systemFont(ofSize: 15),
                .foregroundColor: UIColor.gray
            ]
        )

        let range = (fullText as NSString).range(of: folderName)
        if range.location != NSNotFound {
            attributedString.addAttribute(
                .font,
                value: UIFont.boldSystemFont(ofSize: 15),
                range: range
            )
        }

        lblTitle.attributedText = attributedString
        lblTitle.textAlignment = .center
        lblTitle.numberOfLines = 0
    }

    @IBAction func tappedCancel(_ sender: Any) {
        self.dismiss(animated: false)
    }

    @IBAction func tappedDelete(_ sender: Any) {
        clickedDelete?()
        self.dismiss(animated: false)
    }
}
