//
//  CreateFolderPopUpVC.swift
//  Gate Global
//
//  Created by Poojagabani on 07/05/26.
//

import UIKit

// Struct to hold folder result data
struct CreateFolderResult {
    var folderName: String
    var vaultTypeName: String?
    var colorTagId: Int?
}

class CreateFolderPopUpVC: UIViewController {

    @IBOutlet weak var collectionViewColors: UICollectionView!{
        didSet {
            collectionViewColors.register(UINib(nibName: "CreateFolderColorsCVCell", bundle: nil), forCellWithReuseIdentifier: "CreateFolderColorsCVCell")
            collectionViewColors.delegate = self
            collectionViewColors.dataSource = self
        }
    }

    @IBOutlet weak var lblPriorty: UILabel!
    @IBOutlet weak var svMainColors: UIStackView!
    @IBOutlet weak var viewSelectType: UIView!
    @IBOutlet weak var txtFolderType: UITextField!
    @IBOutlet weak var txtFolderName: UITextField!

    // Callback for folder creation
    var onSubmit: ((CreateFolderResult) -> Void)?

    // Color tags from API
    var colorList: [MasterColorTag] = []
    var selectedIndex = 0
    var selectedColorTagId: Int?

    // Vault types from API
    var vaultTypes: [VaultType] = []
    var selectedVaultTypeName: String?

    var dropDown = DropDown()
    var addAttachmentVM = AddAttachmentVM()

    override func viewDidLoad() {
        super.viewDidLoad()

        setupTypeDropDown()
        fetchColorTags()
    }

    func fetchColorTags() {
        addAttachmentVM.getGeneralList()

        addAttachmentVM.successGenreal = { [weak self] in
            guard let self = self else { return }
            self.colorList = self.addAttachmentVM.colorList

            // Set default color tag
            if let firstColor = self.colorList.first {
                self.selectedColorTagId = firstColor.id
                self.lblPriorty.text = firstColor.label ?? ""
            }

            self.collectionViewColors.reloadData()
        }

        addAttachmentVM.failureGenreal = { error in
            print("Failed to fetch color tags: \(error)")
        }
    }
    
    func setupTypeDropDown() {
        let arrFolderTypes = ["Audio", "Document", "Excel", "Image", "Video", "Custom"]
        dropDown.dataSource = arrFolderTypes
        dropDown.direction = .bottom
        dropDown.backgroundColor = .white

        dropDown.anchorView = viewSelectType

        dropDown.selectionAction = { [weak self] (index: Int, item: String) in
            self?.txtFolderType.text = item
            self?.selectedVaultTypeName = item
        }
    }

    @IBAction func tappedDismiss(_ sender: Any) {
        self.dismiss(animated: false)

    }
    
    @IBAction func tappedClose(_ sender: Any) {
        self.dismiss(animated: false)
    }
    
    @IBAction func tappedCreate(_ sender: Any) {
        guard let folderName = txtFolderName?.text,
              !folderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            // Show error - folder name is required
            return
        }

        let result = CreateFolderResult(
            folderName: folderName.trimmingCharacters(in: .whitespacesAndNewlines),
            vaultTypeName: selectedVaultTypeName,
            colorTagId: selectedColorTagId
        )

        onSubmit?(result)
        self.dismiss(animated: false)
    }
    
    @IBAction func tappedSelectType(_ sender: Any) {
        dropDown.anchorView = viewSelectType
        dropDown.show()
    }
    

}

extension CreateFolderPopUpVC: UICollectionViewDelegate, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return colorList.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = self.collectionViewColors.dequeueReusableCell(withReuseIdentifier: "CreateFolderColorsCVCell", for: indexPath) as! CreateFolderColorsCVCell

        let colorData = colorList[indexPath.row]
        cell.viewColor.backgroundColor = UIColor(hexString: colorData.hexCode ?? "")
        cell.imgSelectedColor.isHidden = selectedIndex != indexPath.row

        return cell
    }

    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {

        selectedIndex = indexPath.row

        let colorData = colorList[indexPath.row]
        lblPriorty.text = colorData.label ?? ""
        selectedColorTagId = colorData.id

        svMainColors.isHidden = false
        collectionView.reloadData()
    }

}

extension CreateFolderPopUpVC: UICollectionViewDelegateFlowLayout {
    // MARK: - Section Insets
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 0, left: 7, bottom: 0, right: 7)
    }
    // MARK: - Minimum Line Spacing (Vertical)
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 7
    }
    
    // MARK: - Minimum Interitem Spacing (Horizontal)
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 7
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        
        return CGSize(width: 25, height: 25)
    }
    
}
