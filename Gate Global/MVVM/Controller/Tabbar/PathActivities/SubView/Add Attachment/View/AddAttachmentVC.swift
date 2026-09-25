//
//  AddAttachmentVC.swift
//  Gate Global
//
//  Created by Poojagabani on 07/05/26.
//

import UIKit
import UniformTypeIdentifiers

// Protocol for passing attachment result back to CreatePathVC
protocol AddAttachmentDelegate: AnyObject {
    func didAddAttachment(result: AttachmentResult)
}

// Struct to hold attachment result data
struct AttachmentResult {
    var companyId: Int?
    var companyName: String
    var entityId: Int?
    var entityName: String
    var attachmentTypeId: Int
    var attachmentTypeName: String
    var documentName: String
    var referenceNumber: String
    var documentDate: String
    var dueDate: String?
    var expiryDate: String?
    var statusId: Int?
    var statusKey: String?
    var colorTagId: Int?
    var colorHex: String?
    var fileURL: URL?
    var fileName: String
    var mimeType: String?
}

class AddAttachmentVC: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, UIDocumentPickerDelegate {

    @IBOutlet weak var txtSelectType: UITextField!
    @IBOutlet weak var txtDocumentName: UITextField!
    @IBOutlet weak var txtReferenceNum: UITextField!
    @IBOutlet weak var txtDocumentDate: UITextField!
    @IBOutlet weak var txtDueDate: UITextField!
    @IBOutlet weak var txtExpiryDate: UITextField!
    @IBOutlet weak var txtDocumentStatus: UITextField!
    @IBOutlet weak var imgDocument: UIImageView!
    @IBOutlet weak var svFileText: UIStackView!
    @IBOutlet weak var collectionViewColorTag: UICollectionView! {
        didSet {
            collectionViewColorTag.register(UINib(nibName: "CreateFolderColorsCVCell", bundle: nil), forCellWithReuseIdentifier: "CreateFolderColorsCVCell")
            collectionViewColorTag.delegate = self
            collectionViewColorTag.dataSource = self
        }
    }
    @IBOutlet weak var lblColorTagPriority: UILabel!
    @IBOutlet weak var lblUploadDocument: UILabel!

    @IBOutlet weak var txtCompany: UITextField!
    @IBOutlet weak var txtEntity: UITextField!

    // Delegate for passing result back
    weak var delegate: AddAttachmentDelegate?

    // Context passed from CreatePathVC
    var targetType: String = "path" // "path", "track", or "destination"
    var targetId: Int = 0
    var folderId: Int?

    var selectedIndex = 0

    // Selected item IDs
    var selectedCompanyId: Int?
    var selectedEntityId: Int?
    var selectedTypeId: Int?
    var selectedStatusId: Int?
    var selectedStatusKey: String?
    var selectedColorTagId: Int?
    var selectedColorHex: String?

    var typeDropDown = DropDown()
    var statusDropDown = DropDown()
    var companyDropDown = DropDown()
    var entityDropDown = DropDown()

    let documentDatePicker = UIDatePicker()
    let dueDatePicker = UIDatePicker()
    let expiryDatePicker = UIDatePicker()

    var addAddtachmentVM = AddAttachmentVM()
    var isUploadDocument: Bool = false
    var selectedFileURL: URL?
    var selectedFileName: String = ""
    var selectedMimeType: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        addAddtachmentVM.getGeneralList()
        addAddtachmentVM.getLockUp()
        
        addAddtachmentVM.successGenreal = {
            
            self.collectionViewColorTag.reloadData()
            DispatchQueue.main.async {
                self.setupDropDowns()
            }
            
        }
        addAddtachmentVM.failureGenreal = { (error) in
            self.setUpMakeToast(msg: error)
        }
        
        addAddtachmentVM.successLookUps = {
            
            DispatchQueue.main.async {
                self.setupDropDowns()
            }
            
        }
        addAddtachmentVM.failureLookUps = { (error) in
            self.setUpMakeToast(msg: error)
        }
        

        setupDatePickers()
        // Do any additional setup after loading the view.
    }
    
    func setupDropDowns() {

        // Type Dropdown
        var type: [String] = []
        for obj in addAddtachmentVM.valueList {
            type.append(obj.name ?? "")
        }

        typeDropDown.dataSource = type
        typeDropDown.direction = .bottom
        typeDropDown.anchorView = txtSelectType

        typeDropDown.selectionAction = { [weak self] index, item in
            guard let self = self else { return }
            self.txtSelectType.text = item
            if index < self.addAddtachmentVM.valueList.count {
                self.selectedTypeId = self.addAddtachmentVM.valueList[index].id
            }
        }

        // Status Dropdown
        var status: [String] = []
        for obj in addAddtachmentVM.statusList {
            status.append(obj.label ?? "")
        }

        statusDropDown.dataSource = status
        statusDropDown.direction = .bottom
        statusDropDown.anchorView = txtDocumentStatus

        statusDropDown.selectionAction = { [weak self] index, item in
            guard let self = self else { return }
            self.txtDocumentStatus.text = item
            if index < self.addAddtachmentVM.statusList.count {
                let statusItem = self.addAddtachmentVM.statusList[index]
                self.selectedStatusId = statusItem.id
                self.selectedStatusKey = statusItem.key
            }
        }

        // Set default status (first item) like Android
        if let firstStatus = addAddtachmentVM.statusList.first {
            txtDocumentStatus.text = firstStatus.label ?? ""
            selectedStatusId = firstStatus.id
            selectedStatusKey = firstStatus.key
        }

        // Company Dropdown
        var companyList: [String] = []
        for obj in addAddtachmentVM.companyList {
            companyList.append(obj.name ?? "")
        }

        companyDropDown.dataSource = companyList
        companyDropDown.direction = .bottom
        companyDropDown.anchorView = txtCompany

        companyDropDown.selectionAction = { [weak self] index, item in
            guard let self = self else { return }
            self.txtCompany.text = item
            if index < self.addAddtachmentVM.companyList.count {
                self.selectedCompanyId = self.addAddtachmentVM.companyList[index].id
            }
        }

        // Entity Dropdown
        var entityList: [String] = []
        for obj in addAddtachmentVM.entityList {
            entityList.append(obj.name ?? "")
        }

        entityDropDown.dataSource = entityList
        entityDropDown.direction = .bottom
        entityDropDown.anchorView = txtEntity

        entityDropDown.selectionAction = { [weak self] index, item in
            guard let self = self else { return }
            self.txtEntity.text = item
            if index < self.addAddtachmentVM.entityList.count {
                self.selectedEntityId = self.addAddtachmentVM.entityList[index].id
            }
        }

        // Set default color tag (first item) like Android
        if addAddtachmentVM.colorList.count > 0 {
            selectedIndex = 0
            let firstColor = addAddtachmentVM.colorList[0]
            selectedColorTagId = firstColor.id
            selectedColorHex = firstColor.hexCode
            lblColorTagPriority.text = firstColor.label ?? ""
        }
    }
    
    func setupDatePickers() {
        
        setupDatePicker(documentDatePicker, textField: txtDocumentDate)
        setupDatePicker(dueDatePicker, textField: txtDueDate)
        setupDatePicker(expiryDatePicker, textField: txtExpiryDate)
    }
    
    func setupDatePicker(_ picker: UIDatePicker, textField: UITextField) {
        
        picker.datePickerMode = .date
        
        if #available(iOS 13.4, *) {
            picker.preferredDatePickerStyle = .wheels
        }
        
        textField.inputView = picker
        
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        
        let doneBtn = UIBarButtonItem(
            title: "Done",
            style: .plain,
            target: self,
            action: #selector(doneDateTapped)
        )
        
        toolbar.setItems([doneBtn], animated: true)
        textField.inputAccessoryView = toolbar
    }
    
    @objc func doneDateTapped() {
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        
        if txtDocumentDate.isFirstResponder {
            txtDocumentDate.text = formatter.string(from: documentDatePicker.date)
        }
        
        if txtDueDate.isFirstResponder {
            txtDueDate.text = formatter.string(from: dueDatePicker.date)
        }
        
        if txtExpiryDate.isFirstResponder {
            txtExpiryDate.text = formatter.string(from: expiryDatePicker.date)
        }
        
        view.endEditing(true)
    }
    
    @IBAction func tappedBack(_ sender: Any) {
        navigationController?.popViewController(animated: true)
    }
    
    @IBAction func tappedType(_ sender: Any) {
        typeDropDown.show()
    }
    
    @IBAction func tappedComany(_ sender: Any) {
        companyDropDown.show()
    }
    @IBAction func tappedEntity(_ sender: Any) {
        entityDropDown.show()
    }
    
    @IBAction func tappedDocumentDate(_ sender: Any) {
        txtDocumentDate.becomeFirstResponder()
    }
    
    @IBAction func tappedDueDate(_ sender: Any) {
        txtDueDate.becomeFirstResponder()
    }
  
    
    @IBAction func tappedExpiryDate(_ sender: Any) {
        txtExpiryDate.becomeFirstResponder()
    }
    
    @IBAction func tappedDocumentStatus(_ sender: Any) {
        statusDropDown.show()
    }
    
    @available(iOS 14.0, *)
    @IBAction func tappedUploadFile(_ sender: Any) {
        let documentPicker = UIDocumentPickerViewController(
            forOpeningContentTypes: [
                .pdf,
                .image,
                .spreadsheet,
                .text,
                .data
            ],
            asCopy: true
        )
        
        documentPicker.delegate = self
        documentPicker.allowsMultipleSelection = false
        
        present(documentPicker, animated: true)
    }
    
    @IBAction func tappedAddAttachment(_ sender: Any) {
        // Company is required (like Android)
        guard let company = txtCompany.text, !company.isEmpty, selectedCompanyId != nil else {
            self.setUpMakeToast(msg: "Please select company")
            return
        }

        // Entity is required (like Android)
        guard let entity = txtEntity.text, !entity.isEmpty, selectedEntityId != nil else {
            self.setUpMakeToast(msg: "Please select entity")
            return
        }

        // Type is required
        guard let type = txtSelectType.text, !type.isEmpty, selectedTypeId != nil else {
            self.setUpMakeToast(msg: "Please select type")
            return
        }

        // Document date is required
        guard let documentDate = txtDocumentDate.text, !documentDate.isEmpty else {
            self.setUpMakeToast(msg: "Please select document date")
            return
        }

        // Reference Number (ID) is required
        guard let referenceNumber = txtReferenceNum.text, !referenceNumber.isEmpty else {
            self.setUpMakeToast(msg: "Please enter ID")
            return
        }

        // File is required
        guard isUploadDocument, let fileURL = selectedFileURL else {
            self.setUpMakeToast(msg: "Please upload file")
            return
        }

        // Due Date is OPTIONAL (unlike before)
        let dueDate = txtDueDate.text?.isEmpty == false ? txtDueDate.text : nil

        // Expiry Date is OPTIONAL (unlike before)
        let expiryDate = txtExpiryDate.text?.isEmpty == false ? txtExpiryDate.text : nil

        // Document Name fallback to reference number if empty (like Android)
        let documentName = txtDocumentName.text?.isEmpty == false ? txtDocumentName.text! : referenceNumber

        // Convert date format from dd/MM/yyyy to yyyy-MM-dd for API
        let isoDocumentDate = convertToISODate(documentDate)
        let isoDueDate = dueDate != nil ? convertToISODate(dueDate!) : nil
        let isoExpiryDate = expiryDate != nil ? convertToISODate(expiryDate!) : nil

        // Create result object
        let result = AttachmentResult(
            companyId: selectedCompanyId,
            companyName: company,
            entityId: selectedEntityId,
            entityName: entity,
            attachmentTypeId: selectedTypeId ?? 0,
            attachmentTypeName: type,
            documentName: documentName,
            referenceNumber: referenceNumber,
            documentDate: isoDocumentDate,
            dueDate: isoDueDate,
            expiryDate: isoExpiryDate,
            statusId: selectedStatusId,
            statusKey: selectedStatusKey,
            colorTagId: selectedColorTagId,
            colorHex: selectedColorHex,
            fileURL: fileURL,
            fileName: selectedFileName,
            mimeType: selectedMimeType
        )

        // Pass result back via delegate
        delegate?.didAddAttachment(result: result)
        navigationController?.popViewController(animated: true)
    }

    // Helper function to convert dd/MM/yyyy to yyyy-MM-dd
    func convertToISODate(_ dateString: String) -> String {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "dd/MM/yyyy"

        let outputFormatter = DateFormatter()
        outputFormatter.dateFormat = "yyyy-MM-dd"

        if let date = inputFormatter.date(from: dateString) {
            return outputFormatter.string(from: date)
        }
        return dateString
    }
    

}

extension AddAttachmentVC {
    
    func openCamera() {
        
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            
            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.delegate = self
            picker.allowsEditing = true
            
            present(picker, animated: true)
        }
    }
    
    func openGallery() {
        
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        picker.allowsEditing = true
        
        present(picker, animated: true)
    }
    
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        if let image = info[.editedImage] as? UIImage {
            imgDocument.image = image
        } else if let image = info[.originalImage] as? UIImage {
            imgDocument.image = image
        }
        
        svFileText.isHidden = true
        
        picker.dismiss(animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController,
                        didPickDocumentsAt urls: [URL]) {

        guard let fileURL = urls.first else { return }

        // Store file details
        isUploadDocument = true
        selectedFileURL = fileURL
        selectedFileName = fileURL.lastPathComponent

        // Get MIME type from file extension
        selectedMimeType = getMimeType(for: fileURL)

        // Update UI
        lblUploadDocument.text = selectedFileName

        print("Selected File:", fileURL)
        print("File Name:", selectedFileName)
        print("MIME Type:", selectedMimeType ?? "unknown")
    }

    // Helper function to get MIME type from file URL
    func getMimeType(for url: URL) -> String {
        let pathExtension = url.pathExtension.lowercased()

        switch pathExtension {
        case "pdf":
            return "application/pdf"
        case "jpg", "jpeg":
            return "image/jpeg"
        case "png":
            return "image/png"
        case "gif":
            return "image/gif"
        case "doc":
            return "application/msword"
        case "docx":
            return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        case "xls":
            return "application/vnd.ms-excel"
        case "xlsx":
            return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        case "txt":
            return "text/plain"
        case "csv":
            return "text/csv"
        default:
            return "application/octet-stream"
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print("Document Picker Cancelled")
    }
}

extension AddAttachmentVC: UICollectionViewDelegate, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return addAddtachmentVM.colorList.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = self.collectionViewColorTag.dequeueReusableCell(withReuseIdentifier: "CreateFolderColorsCVCell", for: indexPath) as! CreateFolderColorsCVCell
        
        let dicData = addAddtachmentVM.colorList[indexPath.row]
        cell.viewColor.backgroundColor = UIColor(hexString: dicData.hexCode ?? "")
        
        cell.imgSelectedColor.isHidden = selectedIndex != indexPath.row
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        didSelectItemAt indexPath: IndexPath) {

        let dicData = addAddtachmentVM.colorList[indexPath.row]

        selectedIndex = indexPath.row
        lblColorTagPriority.text = dicData.label ?? ""

        // Store selected color tag ID and hex
        selectedColorTagId = dicData.id
        selectedColorHex = dicData.hexCode

        collectionView.reloadData()
    }
    
}

extension AddAttachmentVC: UICollectionViewDelegateFlowLayout {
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
