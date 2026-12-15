//
//  CreatePathVC.swift
//  Gate Global
//
//  Created by Poojagabani on 04/05/26.
//

import UIKit
import SafariServices

enum ActiveField {
    case pathType, trackName, destination
}

class CreatePathVC: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, AddAttachmentDelegate {

    @IBOutlet weak var txtPathName: UITextField!
    @IBOutlet weak var txtPathType: UITextField!
    @IBOutlet weak var txtViewDes: UITextView!
    @IBOutlet weak var txtContactPersonName: UITextField!
    @IBOutlet weak var txtPhoneNum: UITextField!
    @IBOutlet weak var txtEmail: UITextField!
    @IBOutlet weak var txtAddress: UITextField!
    @IBOutlet weak var switchLiveChat: UISwitch!
    @IBOutlet weak var svSelectPhotoText: UIStackView!
    @IBOutlet weak var imgPathPhoto: UIImageView!
    @IBOutlet weak var viewPathNamePopUp: PathNameListView!
    @IBOutlet weak var viewSelectPathType: UIView!
    @IBOutlet weak var txtTrackName: UITextField!
    @IBOutlet weak var btnAddDestination: UIButton!
    @IBOutlet weak var svMainTrackName: UIStackView!
    @IBOutlet weak var svMainDestination: UIStackView!
    @IBOutlet weak var txtDestination: UITextField!
    @IBOutlet weak var viewTrackNamePopUp: PathNameListView!
    @IBOutlet weak var viewDestinationPopUp: PathNameListView!
    @IBOutlet weak var viewAddDestinationBtn: UIView!
    @IBOutlet weak var tblPathVault: UITableView!
    @IBOutlet weak var heightConstPathVault: NSLayoutConstraint!
    @IBOutlet weak var lblTrackVaultHeader: UILabel!
    @IBOutlet weak var collectionViewMembersList: UICollectionView! {
        didSet {
            collectionViewMembersList.register(UINib(nibName: "MembersListCVCell", bundle: nil), forCellWithReuseIdentifier: "MembersListCVCell")
            collectionViewMembersList.delegate = self
            collectionViewMembersList.dataSource = self
        }
    }
    @IBOutlet weak var heightConstMemberListCV: NSLayoutConstraint!
    @IBOutlet weak var viewAddTrackBtn: UIView! {
        didSet {
            viewAddTrackBtn.isHidden = true
        }
    }
    
    var dropDown = DropDown()

    var pathTypes = ["Internal", "External"]

    var vaultRootItems: [PathVaultItem] = []
    private var vaultDisplayItems: [PathVaultItem] = []

    // Folder navigation mode
    var currentFolderPath: [PathVaultItem] = []
    @IBOutlet weak var lblBreadcrumb: UILabel!
    @IBOutlet weak var btnBreadcrumbBack: UIButton!

    // Path Steps
    @IBOutlet weak var tblPathSteps: UITableView!
    @IBOutlet weak var lblNoSteps: UILabel!
    @IBOutlet weak var heightConstPathSteps: NSLayoutConstraint!
    @IBOutlet weak var heightConstStepsSection: NSLayoutConstraint!
    @IBOutlet weak var viewAddStepBtn: UIView!

    // Path Events
    @IBOutlet weak var tblPathEvents: UITableView!
    @IBOutlet weak var lblNoEvents: UILabel!
    @IBOutlet weak var heightConstPathEvents: NSLayoutConstraint!
    @IBOutlet weak var heightConstEventsSection: NSLayoutConstraint!
    @IBOutlet weak var viewAddEventBtn: UIView!

    var pathStepItems: [StepItem] = []
    var pathEventItems: [EventItem] = []
    private var trackSteps: [String: [StepItem]] = [:]
    private var destinationSteps: [String: [StepItem]] = [:]

    var createPathVM = CreatePathVM()
    
    // MARK: - View Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
       
        viewPathNamePopUp.isHidden = true
        svMainTrackName.isHidden = true
        svMainDestination.isHidden = true
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(addMemberSuccess),
            name: Notification.Name("AddMemberSuccess"),
            object: nil
        )

        setupPathTypeDropDown()
        setupPopups()
        setupPathVault()
        setupPathStepsTable()
        setupPathEventsTable()
        setUpUser()
        styleActionButtons()
        updateAddButtonsVisibility()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh steps/events when returning from step/event screens
        if createPathVM.pathId > 0 {
            refreshStepsForCurrentScope()
            loadEventsForCurrentScope()
        }
    }

    @IBAction func tappedBreadcrumbBack() {
        exitFolderMode()
    }
    
    @objc func addMemberSuccess(_ notification: Notification) {
        if let id = notification.userInfo?["shareable_id"] as? Int {
            self.createPathVM.pathId = id
            self.createPathVM.getPathDetails()
            self.updateAddButtonsVisibility()
        }
    }
    
    // MARK: - setUpAPI
    func setUpUser() {
        
        createPathVM.getPathList()
        
        // Success Response
        createPathVM.successPathList = {
            self.viewPathNamePopUp.pathName = self.createPathVM.pathList
        }
        createPathVM.failurePathList = { msg in
            self.setUpMakeToast(msg: msg)
        }
        
        createPathVM.successPathDetails = {
            self.txtPathName.text = self.createPathVM.pathDetails?.name

            self.svMainTrackName.isHidden = (self.createPathVM.pathDetails?.tracks?.count ?? 0) > 0 ? false : true
            self.viewAddTrackBtn.isHidden = (self.createPathVM.pathDetails?.tracks?.count ?? 0) > 0 ? true : false

            let allData = Track(
                id: 0,
                name: "All",
                description: "",
                order: 0,
                colorTagId: 0,
                members: [],
                membersCount: 0,
                vault: nil,
                destinations: [],
                steps: []
            )

            self.viewTrackNamePopUp.trackName = [allData] + (self.createPathVM.pathDetails?.tracks ?? [])

            let allDestinations = Destination(
                id: 0,
                name: "All",
                description: "",
                order: 0,
                colorTagId: 0,
                members: [],
                membersCount: 0,
                vault: nil,
                steps: []
            )

            let trackDetails = self.createPathVM.pathDetails?.tracks?.first(where: { $0.id == self.createPathVM.track_id })

            self.viewDestinationPopUp.destination = [allDestinations] + (trackDetails?.destinations ?? [])

            self.svMainDestination.isHidden = (trackDetails?.destinations?.count ?? 0) > 0 ? false : true
            self.viewAddDestinationBtn.isHidden = (trackDetails?.destinations?.count ?? 0) > 0 ? true : false

            // Load vault data from API response
            self.loadVaultFromPathDetails()
            self.loadStepsFromDetail()
            self.loadEventsForCurrentScope()
            self.collectionViewMembersList.reloadData()
        }
        createPathVM.failurePathDetails = { msg in
            self.setUpMakeToast(msg: msg)
        }
        
        createPathVM.successCreateTrack = {
            self.txtTrackName.text = self.createPathVM.trackDetails?.name ?? ""
            self.createPathVM.track_id = self.createPathVM.trackDetails?.id ?? 0
            
            self.createPathVM.getPathDetails()
            
        }
        createPathVM.failureCreateTrack = { msg in
            self.setUpMakeToast(msg: msg)
        }
        
        createPathVM.successCreatePath = {
            self.createPathVM.getPathList()
            self.createPathVM.getPathDetails()
            self.updateAddButtonsVisibility()
        }
        createPathVM.failureCreatePath = { msg in
            self.setUpMakeToast(msg: msg)
        }
        
        createPathVM.successCreateDestinations = {
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureCreateDestinations = { msg in
            self.setUpMakeToast(msg: msg)
        }
        
        createPathVM.successDeleteMember = {
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureDeleteMember = { msg in
            self.setUpMakeToast(msg: msg)
        }

        // Upload Attachment callbacks
        createPathVM.successUploadAttachment = {
            self.setUpMakeToast(msg: "Attachment uploaded successfully")
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureUploadAttachment = { msg in
            self.setUpMakeToast(msg: msg)
        }

        // Create Folder callbacks
        createPathVM.successCreateFolder = {
            self.setUpMakeToast(msg: "Folder created successfully")
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureCreateFolder = { msg in
            self.setUpMakeToast(msg: msg)
        }

        // Update Folder callbacks
        createPathVM.successUpdateFolder = {
            self.setUpMakeToast(msg: "Folder updated successfully")
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureUpdateFolder = { msg in
            self.setUpMakeToast(msg: msg)
        }

        // Delete Folder callbacks
        createPathVM.successDeleteFolder = {
            self.setUpMakeToast(msg: "Folder deleted successfully")
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureDeleteFolder = { msg in
            self.setUpMakeToast(msg: msg)
        }

        // Delete Attachment callbacks
        createPathVM.successDeleteAttachment = {
            self.setUpMakeToast(msg: "Attachment deleted successfully")
            self.createPathVM.getPathDetails()
        }
        createPathVM.failureDeleteAttachment = { msg in
            self.setUpMakeToast(msg: msg)
        }
    }
    
    // MARK: - Action Method
    @IBAction func tappedBack(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func tappedPathName(_ sender: Any) {
        showPopup(viewPathNamePopUp)
    }
    
    @IBAction func tappedPathType(_ sender: Any) {
        dropDown.anchorView = txtPathType
        dropDown.show()
    }
    
    @IBAction func tappedPathLogo(_ sender: Any) {
        let alert = UIAlertController(title: "Select Path Logo", message: nil, preferredStyle: .actionSheet)
        
        // Camera
        alert.addAction(UIAlertAction(title: "Camera", style: .default, handler: { _ in
            self.openCamera()
        }))
        
        // Gallery
        alert.addAction(UIAlertAction(title: "Gallery", style: .default, handler: { _ in
            self.openGallery()
        }))
        
        // Cancel
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        self.present(alert, animated: true)
    }
    
    @IBAction func tappedTrackName(_ sender: Any) {
        showPopup(viewTrackNamePopUp)
    }
    @IBAction func tappedAddTrackName(_ sender: Any) {
        let vc = AddNewPathPopUpVC()
        vc.modalPresentationStyle = .overFullScreen

        // ✅ SET TYPE PROPERTY INSTEAD
        vc.actionType = .addNewTrack

        vc.onSubmit = { value in
            self.createPathVM.createTrackName(name: value)
    
        }

        self.present(vc, animated: false)
    }
    
    @IBAction func tappedAddDestination(_ sender: Any) {
        let vc = AddNewPathPopUpVC()
        vc.modalPresentationStyle = .overFullScreen
        vc.actionType = .addNewDestination
        
        vc.onSubmit = { [weak self] value in
            guard let self = self else { return }
            self.createPathVM.createDestinations(name: value)
        }
        
        self.present(vc, animated: false)
    }
    
    @IBAction func tappedDestination(_ sender: Any) {
        showPopup(viewDestinationPopUp)
    }
    
    @IBAction func tappedAddStep(_ sender: Any) {
        guard let pathName = txtPathName.text,
              !pathName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            setUpMakeToast(msg: "Please select path name")
            return
        }
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }
        let targetName: String
        switch target.type {
        case "destination":
            let d = txtDestination.text?.trimmingCharacters(in: .whitespaces) ?? ""
            targetName = d.isEmpty ? pathName : d
        case "track":
            let t = txtTrackName.text?.trimmingCharacters(in: .whitespaces) ?? ""
            targetName = t.isEmpty ? pathName : t
        default:
            targetName = pathName
        }
        let vc = UpdateStepVC(mode: .create(
            targetType: target.type,
            targetId: target.id,
            targetName: targetName
        ))
        navigationController?.pushViewController(vc, animated: true)
    }

    @IBAction func tappedAddEvent(_ sender: Any) {
        guard let pathName = txtPathName.text,
              !pathName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            setUpMakeToast(msg: "Please select path name")
            return
        }
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }
        let trackName = txtTrackName.text?.trimmingCharacters(in: .whitespaces)
        let destName = txtDestination.text?.trimmingCharacters(in: .whitespaces)
        let vc = CreateEventVC(mode: .create(
            targetType: target.type,
            targetId: target.id,
            pathName: pathName,
            trackName: trackName?.isEmpty == false ? trackName : nil,
            destinationName: destName?.isEmpty == false ? destName : nil
        ))
        navigationController?.pushViewController(vc, animated: true)
    }

    @IBAction func tappedCalendarEvents(_ sender: Any) {
        let pathName = txtPathName.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trackName = txtTrackName.text?.trimmingCharacters(in: .whitespaces)
        let destName = txtDestination.text?.trimmingCharacters(in: .whitespaces)

        var scope = EventScopeFilter()
        scope.pathName = pathName.isEmpty ? nil : pathName
        scope.pathId = createPathVM.pathId > 0 ? createPathVM.pathId : nil
        scope.trackId = createPathVM.track_id > 0 ? createPathVM.track_id : nil
        scope.trackName = trackName?.isEmpty == false ? trackName : nil
        scope.destinationId = createPathVM.destination_id > 0 ? createPathVM.destination_id : nil
        scope.destinationName = destName?.isEmpty == false ? destName : nil

        let vc = CalendarEventsVC(scope: scope)
        navigationController?.pushViewController(vc, animated: true)
    }

    @IBAction func tappedAddAttachment(_ sender: Any) {
        guard let pathName = txtPathName.text,
              !pathName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        // Get current target (path, track, or destination)
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        // Get current folder ID if inside a folder (folder navigation mode)
        var folderId: Int? = nil
        if let currentFolder = currentFolderPath.last {
            folderId = Int(currentFolder.id.replacingOccurrences(of: "folder_", with: ""))
        }

        let vc = AddAttachmentVC()
        vc.delegate = self
        vc.targetType = target.type
        vc.targetId = target.id
        vc.folderId = folderId

        navigationController?.pushViewController(vc, animated: true)
    }

    // MARK: - AddAttachmentDelegate
    func didAddAttachment(result: AttachmentResult) {
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "No target selected")
            return
        }

        guard let fileURL = result.fileURL else {
            setUpMakeToast(msg: "No file selected")
            return
        }

        createPathVM.uploadAttachment(
            targetType: target.type,
            targetId: target.id,
            folderId: nil, // TODO: Pass current folder ID if in folder mode
            companyId: result.companyId ?? 0,
            entityId: result.entityId ?? 0,
            attachmentTypeId: result.attachmentTypeId,
            documentReferenceNumber: result.referenceNumber,
            documentDate: result.documentDate,
            dueDate: result.dueDate,
            expiryDate: result.expiryDate,
            colorTagId: result.colorTagId,
            documentStatusId: result.statusId,
            fileURL: fileURL,
            fileName: result.fileName,
            mimeType: result.mimeType
        )
    }
    
    @IBAction func tappedCreateFolder(_ sender: Any) {
        guard let pathName = txtPathName.text,
              !pathName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        // Get current target
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        // Get current folder ID if inside a folder (folder navigation mode)
        var parentFolderId: Int? = nil
        if let currentFolder = currentFolderPath.last {
            parentFolderId = Int(currentFolder.id.replacingOccurrences(of: "folder_", with: ""))
        }

        let vc = CreateFolderPopUpVC(nibName: "CreateFolderPopUpVC", bundle: nil)
        vc.modalPresentationStyle = .overFullScreen

        vc.onSubmit = { [weak self] result in
            guard let self = self else { return }

            self.createPathVM.createFolder(
                targetType: target.type,
                targetId: target.id,
                folderName: result.folderName,
                folderType: result.vaultTypeName,
                parentFolderId: parentFolderId,
                colorTagId: result.colorTagId
            )
        }

        self.present(vc, animated: false)
    }
    
    
    func showPopup(_ popup: UIView?) {
        guard let popup = popup else { return }

        let isSamePopupVisible = !popup.isHidden

        viewPathNamePopUp?.isHidden = true
        viewTrackNamePopUp?.isHidden = true
        viewDestinationPopUp?.isHidden = true

        if isSamePopupVisible { return }

        popup.alpha = 0
        popup.isHidden = false

        UIView.animate(withDuration: 0.25) {
            popup.alpha = 1
        }
    }
    
    func setupPopups() {
        
        if let popup = viewPathNamePopUp {
            popup.isHidden = true
            setupPopup(popup, type: .addNewPath)
        }
        
        if let popup = viewTrackNamePopUp {
            popup.isHidden = true
            setupPopup(popup, type: .addNewTrack)
        }
        
        if let popup = viewDestinationPopUp {
            popup.isHidden = true
            setupPopup(popup, type: .addNewDestination)
        }
    }
    
    func setupPathTypeDropDown() {
        dropDown.dataSource = pathTypes
        dropDown.direction = .bottom
        dropDown.backgroundColor = .white

        if let first = pathTypes.first {
            txtPathType.text = first
        }

        dropDown.selectionAction = { [weak self] (index: Int, item: String) in
            self?.txtPathType.text = item
        }
    }
    
    func setupPopup(_ popup: PathNameListView?, type: PathAction) {

        guard let popup = popup else { return }

        popup.type = type

        popup.onAction = { [weak self] action in
            guard let self = self else { return }

            popup.isHidden = true

            let vc = AddNewPathPopUpVC()
            vc.modalPresentationStyle = .overFullScreen

            // ✅ SET TYPE PROPERTY INSTEAD
            vc.actionType = action

            vc.onSubmit = { value in
                switch action {
                case .addNewPath:
                    self.createPathVM.createPathName(name: value)
                    

                case .addNewTrack:
                    self.createPathVM.createTrackName(name: value)

                case .addNewDestination:
                    self.createPathVM.createDestinations(name: value)
                    
                }
            }

            self.present(vc, animated: false)
        }
        
        popup.onSelect = { [weak self] value, id in
            guard let self = self else { return }

            switch type {
            case .addNewPath:
                createPathVM.pathId = id
                createPathVM.track_id = 0  // Reset track when path changes
                createPathVM.destination_id = 0  // Reset destination when path changes
                createPathVM.getPathDetails()
                updateAddButtonsVisibility()

            case .addNewTrack:
                let trackDetails = createPathVM.pathDetails?.tracks?.first(where: { $0.id == id })

                self.txtTrackName.text = trackDetails?.name
                self.createPathVM.track_id = trackDetails?.id ?? 0
                self.createPathVM.destination_id = 0  // Reset destination when track changes

                createPathVM.getPathDetails()

                self.txtDestination.text = self.viewDestinationPopUp.defaultOption

            case .addNewDestination:
                self.txtDestination.text = value
                self.createPathVM.destination_id = id
                self.refreshStepsForCurrentScope()
                self.loadEventsForCurrentScope()
            }

            popup.isHidden = true
        }
        
    }
    
    func openCamera() {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.delegate = self
            picker.allowsEditing = true
            present(picker, animated: true)
        } else {
            print("Camera not available")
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
            imgPathPhoto.image = image
        } else if let image = info[.originalImage] as? UIImage {
            imgPathPhoto.image = image
        }
        
        svSelectPhotoText.isHidden = true

        picker.dismiss(animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    // MARK: - Path Vault Setup

    func setupPathVault() {
        tblPathVault?.register(UINib(nibName: "PathVaultCell", bundle: nil), forCellReuseIdentifier: "PathVaultCell")
        tblPathVault?.dataSource = self
        tblPathVault?.delegate = self
        tblPathVault?.separatorStyle = .none

        loadSampleVaultData()
    }

    func setupPathStepsTable() {
        tblPathSteps.register(UINib(nibName: "MyStepsTblViewCell", bundle: nil), forCellReuseIdentifier: "MyStepsTblViewCell")
        tblPathSteps.dataSource = self
        tblPathSteps.delegate = self
        tblPathSteps.separatorStyle = .none
        tblPathSteps.isScrollEnabled = false
    }

    func setupPathEventsTable() {
        tblPathEvents.dataSource = self
        tblPathEvents.delegate = self
        tblPathEvents.separatorStyle = .none
        tblPathEvents.isScrollEnabled = false
    }

    func styleActionButtons() {
        let gold = UIColor.systemYellow
        for view in [viewAddStepBtn, viewAddEventBtn] {
            guard let v = view else { continue }
            v.backgroundColor = gold
            v.layer.cornerRadius = 20
            v.layer.masksToBounds = true
        }
        // Update label colors for readability
        for v in [viewAddStepBtn, viewAddEventBtn] {
            v?.subviews.compactMap { $0 as? UILabel }.forEach {
                $0.font = UIFont.boldSystemFont(ofSize: 14)
                $0.textColor = UIColor(red: 0.18, green: 0.14, blue: 0.04, alpha: 1.0)
            }
        }
    }

    func updateAddButtonsVisibility() {
        let hasPath = createPathVM.pathId > 0
        viewAddStepBtn?.isHidden = !hasPath
        viewAddEventBtn?.isHidden = !hasPath
        updateStepsUI()
        updateEventsUI()
    }

    func updateStepsUI() {
        let hasPath = createPathVM.pathId > 0
        let hasSteps = !pathStepItems.isEmpty
        lblNoSteps?.isHidden = hasSteps || !hasPath
        tblPathSteps?.isHidden = !hasSteps
        let rowH: CGFloat = 80
        let tableH: CGFloat = hasSteps ? CGFloat(pathStepItems.count) * rowH : 0
        heightConstPathSteps?.constant = tableH
        // No path: just header (60pt). Path+no steps: header+button+label (150pt). Path+steps: 150+tableH
        let baseH: CGFloat = hasPath ? 150 : 60
        heightConstStepsSection?.constant = baseH + (hasSteps ? tableH : 0)
        tblPathSteps?.reloadData()
    }

    func updateEventsUI() {
        let hasPath = createPathVM.pathId > 0
        let hasEvents = !pathEventItems.isEmpty
        lblNoEvents?.isHidden = hasEvents || !hasPath
        tblPathEvents?.isHidden = !hasEvents
        let rowH: CGFloat = 60
        let tableH: CGFloat = hasEvents ? CGFloat(pathEventItems.count) * rowH : 0
        heightConstPathEvents?.constant = tableH
        let baseH: CGFloat = hasPath ? 150 : 60
        heightConstEventsSection?.constant = baseH + (hasEvents ? tableH : 0)
        tblPathEvents?.reloadData()
    }

    func loadStepsFromDetail() {
        guard let details = createPathVM.pathDetails else { return }
        // Store steps per scope
        pathStepItems = details.steps ?? []
        trackSteps = [:]
        destinationSteps = [:]
        details.tracks?.forEach { track in
            if let name = track.name {
                trackSteps[name] = track.steps ?? []
                track.destinations?.forEach { dest in
                    if let dname = dest.name {
                        destinationSteps["\(name)::\(dname)"] = dest.steps ?? []
                    }
                }
            }
        }
        refreshStepsForCurrentScope()
    }

    func refreshStepsForCurrentScope() {
        let trackName = txtTrackName.text ?? ""
        let destName = txtDestination.text ?? ""
        if createPathVM.destination_id > 0, !destName.isEmpty, destName != "All" {
            let key = "\(trackName)::\(destName)"
            pathStepItems = destinationSteps[key] ?? []
        } else if createPathVM.track_id > 0, !trackName.isEmpty, trackName != "All" {
            pathStepItems = trackSteps[trackName] ?? []
        } else {
            pathStepItems = createPathVM.pathDetails?.steps ?? []
        }
        updateStepsUI()
    }

    func loadEventsForCurrentScope() {
        guard let target = createPathVM.getCurrentTarget() else {
            pathEventItems = []
            updateEventsUI()
            return
        }
        createPathVM.successGetEvents = { [weak self] events in
            DispatchQueue.main.async {
                self?.pathEventItems = events
                self?.updateEventsUI()
            }
        }
        createPathVM.failureGetEvents = { [weak self] _ in
            DispatchQueue.main.async {
                self?.pathEventItems = []
                self?.updateEventsUI()
            }
        }
        createPathVM.getEvents(type: target.type, id: target.id)
    }

    func loadSampleVaultData() {
        vaultRootItems = []
        lblTrackVaultHeader?.isHidden = true
        reloadVaultData()
    }

    // MARK: - Load Vault from API Response
    func loadVaultFromPathDetails() {
        vaultRootItems = []

        guard let pathDetails = createPathVM.pathDetails else {
            lblTrackVaultHeader?.isHidden = true
            reloadVaultData()
            return
        }

        // Add root level vault items (Path Vault)
        if let vault = pathDetails.vault {
            addVaultItemsFromVault(vault, toParent: nil)
        }

        // Add Track Vault section if there are tracks
        let hasTracks = (pathDetails.tracks?.count ?? 0) > 0
        lblTrackVaultHeader?.isHidden = !hasTracks

        if hasTracks, let tracks = pathDetails.tracks {
            for track in tracks {
                let trackChildren = buildTrackChildren(track: track)
                let trackItem = PathVaultItem(
                    id: "track_\(track.id ?? 0)",
                    name: track.name ?? "",
                    type: .trackVault,
                    children: trackChildren.isEmpty ? [PathVaultItem(name: "", type: .noItems)] : trackChildren,
                    isSection: true
                )
                vaultRootItems.append(trackItem)
            }
        }

        reloadVaultData()
    }

    func buildTrackChildren(track: Track) -> [PathVaultItem] {
        var children: [PathVaultItem] = []

        // Add track vault items (folders and attachments)
        if let vault = track.vault {
            children.append(contentsOf: convertVaultToItems(vault))
        }

        // Add Destination Vault section if there are destinations
        if let destinations = track.destinations, !destinations.isEmpty {
            let destHeader = PathVaultItem(
                name: "Destination Vault",
                type: .sectionHeader,
                isSectionHeader: true
            )
            children.append(destHeader)

            for dest in destinations {
                let destChildren = convertVaultToItems(dest.vault)
                let destItem = PathVaultItem(
                    id: "dest_\(dest.id ?? 0)",
                    name: dest.name ?? "",
                    type: .destinationVault,
                    children: destChildren.isEmpty ? [PathVaultItem(name: "", type: .noItems)] : destChildren,
                    isSection: true
                )
                children.append(destItem)
            }
        }

        return children
    }

    func convertVaultToItems(_ vault: Vault?) -> [PathVaultItem] {
        var items: [PathVaultItem] = []

        guard let vault = vault else { return items }

        // Convert folders
        if let folders = vault.folders {
            for folder in folders {
                items.append(convertFolderToItem(folder))
            }
        }

        // Convert attachments
        if let attachments = vault.attachments {
            for attachment in attachments {
                items.append(convertAttachmentToItem(attachment))
            }
        }

        return items
    }

    func convertFolderToItem(_ folder: Folder) -> PathVaultItem {
        var children: [PathVaultItem] = []

        // Convert child folders
        if let childFolders = folder.children {
            for childFolder in childFolders {
                children.append(convertFolderToItem(childFolder))
            }
        }

        // Convert attachments in folder
        if let attachments = folder.attachments {
            for attachment in attachments {
                children.append(convertAttachmentToItem(attachment))
            }
        }

        // Get folder color from colorTag
        let folderColor = getFolderColor(from: folder.colorTag?.hexCode)

        return PathVaultItem(
            id: "folder_\(folder.id ?? 0)",
            name: folder.name ?? "",
            type: .folder,
            children: children,
            author: nil,
            statusColor: .none,
            folderColor: folderColor,
            colorTagHex: folder.colorTag?.hexCode,  // Pass actual hex color
            colorTagId: folder.colorTagId,  // Pass color tag ID for edit
            fileTypeLabel: folder.type  // Pass folder type for edit
        )
    }

    func convertAttachmentToItem(_ attachment: Attachment) -> PathVaultItem {
        // Determine file type based on mime type
        let fileType = getFileType(from: attachment.mimeType)
        let fileTypeLabel = getFileTypeLabel(from: attachment.mimeType)

        return PathVaultItem(
            id: "file_\(attachment.id ?? 0)",
            name: attachment.fileName ?? "",
            type: fileType,
            author: attachment.uploadedByUser?.name,
            statusColor: .none,
            colorTagHex: nil,
            mimeType: attachment.mimeType,
            fileTypeLabel: fileTypeLabel,
            filePath: attachment.filePath  // Store file URL for preview
        )
    }

    // Helper to get file type label like "JPEG Image", "PDF Document"
    func getFileTypeLabel(from mimeType: String?) -> String? {
        guard let mimeType = mimeType?.lowercased() else { return nil }

        if mimeType.contains("jpeg") || mimeType.contains("jpg") {
            return "JPEG Image"
        } else if mimeType.contains("png") {
            return "PNG Image"
        } else if mimeType.contains("gif") {
            return "GIF Image"
        } else if mimeType.contains("pdf") {
            return "PDF Document"
        } else if mimeType.contains("word") || mimeType.contains("doc") {
            return "Word Document"
        } else if mimeType.contains("excel") || mimeType.contains("spreadsheet") || mimeType.contains("xls") {
            return "Excel Spreadsheet"
        } else if mimeType.contains("text") {
            return "Text File"
        } else if mimeType.contains("image") {
            return "Image"
        }
        return nil
    }

    func getFileType(from mimeType: String?) -> PathVaultItemType {
        guard let mimeType = mimeType else { return .file }

        if mimeType.contains("pdf") {
            return .pdf
        } else if mimeType.contains("image") {
            return .image
        } else if mimeType.contains("document") || mimeType.contains("word") {
            return .document
        } else {
            return .file
        }
    }

    func getFolderColor(from hexCode: String?) -> PathVaultFolderColor {
        guard let hex = hexCode?.lowercased() else { return .default }

        if hex.contains("ff") && hex.contains("00") && !hex.contains("0000ff") {
            return .yellow
        } else if hex.contains("00ff") || hex.contains("green") {
            return .green
        } else if hex.contains("ff0000") || hex.contains("red") {
            return .red
        } else if hex.contains("gray") || hex.contains("808080") {
            return .gray
        }
        return .default
    }

    func getStatusColor(from hexCode: String?) -> PathVaultStatusColor {
        guard let hex = hexCode?.lowercased() else { return .none }

        if hex.contains("ff") && hex.contains("00") && !hex.contains("0000ff") {
            return .yellow
        } else if hex.contains("00ff") || hex.contains("green") {
            return .green
        } else if hex.contains("ff0000") || hex.contains("red") {
            return .red
        } else if hex.contains("gray") || hex.contains("808080") {
            return .gray
        }
        return .none
    }

    func addVaultItemsFromVault(_ vault: Vault, toParent parent: PathVaultItem?) {
        let items = convertVaultToItems(vault)
        if let parent = parent {
            for item in items {
                parent.addChild(item)
            }
        } else {
            vaultRootItems.append(contentsOf: items)
        }
    }

    func reloadVaultData() {
        vaultDisplayItems = vaultRootItems.flatMap { $0.flattenedItems() }
        tblPathVault?.reloadData()
        let rowH: CGFloat = 50
        let minH: CGFloat = 40
        let contentH = max(minH, CGFloat(vaultDisplayItems.count) * rowH)
        heightConstPathVault?.constant = contentH
    }

    func addVaultItem(_ item: PathVaultItem, to parent: PathVaultItem? = nil) {
        if let parent = parent {
            parent.addChild(item)
        } else {
            vaultRootItems.append(item)
        }
        reloadVaultData()
    }
}

// MARK: - Path Vault TableView DataSource & Delegate

extension CreatePathVC: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == tblPathVault { return vaultDisplayItems.count }
        if tableView == tblPathSteps { return pathStepItems.count }
        if tableView == tblPathEvents { return pathEventItems.count }
        return 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == tblPathVault {
            let cell = tableView.dequeueReusableCell(withIdentifier: "PathVaultCell", for: indexPath) as! PathVaultCell
            let item = vaultDisplayItems[indexPath.row]
            cell.configure(with: item)
            cell.delegate = self
            return cell
        }
        if tableView == tblPathSteps {
            let cell = tableView.dequeueReusableCell(withIdentifier: "MyStepsTblViewCell", for: indexPath) as! MyStepsTblViewCell
            cell.configure(with: pathStepItems[indexPath.row])
            return cell
        }
        if tableView == tblPathEvents {
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "EventCell")
            let event = pathEventItems[indexPath.row]
            cell.textLabel?.text = event.title ?? "Event"
            cell.detailTextLabel?.text = event.displayDate
            cell.textLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
            cell.selectionStyle = .none
            return cell
        }
        return UITableViewCell()
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if tableView == tblPathVault { return 50 }
        return UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if tableView == tblPathVault {
            let item = vaultDisplayItems[indexPath.row]
            if item.type == .image || item.type == .pdf || item.type == .document || item.type == .file {
                viewFile(item)
            }
        } else if tableView == tblPathSteps {
            let step = pathStepItems[indexPath.row]
            let vc = UpdateStepVC(mode: .update(step: step))
            navigationController?.pushViewController(vc, animated: true)
        }
    }
}

// MARK: - PathVaultCellDelegate

extension CreatePathVC: PathVaultCellDelegate {

    func pathVaultCell(_ cell: PathVaultCell, didToggleExpansionFor item: PathVaultItem) {
        guard let indexPath = tblPathVault?.indexPath(for: cell) else { return }

        item.isExpanded.toggle()

        if item.isExpanded {
            let newItems = item.children.flatMap { $0.flattenedItems() }
            let insertIndex = indexPath.row + 1
            vaultDisplayItems.insert(contentsOf: newItems, at: insertIndex)

            let indexPaths = (0..<newItems.count).map {
                IndexPath(row: insertIndex + $0, section: 0)
            }
            tblPathVault?.insertRows(at: indexPaths, with: .fade)
        } else {
            var removeCount = 0
            func countDescendants(_ parent: PathVaultItem) {
                for child in parent.children {
                    removeCount += 1
                    if child.isExpanded {
                        countDescendants(child)
                    }
                    child.isExpanded = false
                }
            }
            countDescendants(item)

            let removeStart = indexPath.row + 1
            vaultDisplayItems.removeSubrange(removeStart..<(removeStart + removeCount))

            let indexPaths = (0..<removeCount).map {
                IndexPath(row: removeStart + $0, section: 0)
            }
            tblPathVault?.deleteRows(at: indexPaths, with: .fade)
        }

        cell.updateChevronRotation(expanded: item.isExpanded, animated: true)
    }

    func pathVaultCell(_ cell: PathVaultCell, didTapMoreFor item: PathVaultItem) {
        // Show popup menu like Android
        if item.type == .folder {
            showFolderPopupMenu(for: item, from: cell)
        } else {
            showAttachmentPopupMenu(for: item, from: cell)
        }
    }

    private func showFolderPopupMenu(for item: PathVaultItem, from cell: PathVaultCell) {
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)

        // Edit folder action
        let editAction = UIAlertAction(title: "Edit folder", style: .default) { _ in
            self.editFolder(item)
        }
        editAction.setValue(UIImage(systemName: "pencil"), forKey: "image")
        alert.addAction(editAction)

        // Delete folder action
        let deleteAction = UIAlertAction(title: "Delete folder", style: .destructive) { _ in
            self.deleteFolder(item)
        }
        deleteAction.setValue(UIImage(systemName: "trash"), forKey: "image")
        alert.addAction(deleteAction)

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        // For iPad
        if let popover = alert.popoverPresentationController {
            popover.sourceView = cell.btnMore
            popover.sourceRect = cell.btnMore?.bounds ?? .zero
        }

        present(alert, animated: true)
    }

    private func showAttachmentPopupMenu(for item: PathVaultItem, from cell: PathVaultCell) {
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)

        // Edit attachment action
        let editAction = UIAlertAction(title: "Edit attachment", style: .default) { _ in
            self.editAttachment(item)
        }
        editAction.setValue(UIImage(systemName: "pencil"), forKey: "image")
        alert.addAction(editAction)

        // Delete attachment action
        let deleteAction = UIAlertAction(title: "Delete attachment", style: .destructive) { _ in
            self.deleteAttachment(item)
        }
        deleteAction.setValue(UIImage(systemName: "trash"), forKey: "image")
        alert.addAction(deleteAction)

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        // For iPad
        if let popover = alert.popoverPresentationController {
            popover.sourceView = cell.btnMore
            popover.sourceRect = cell.btnMore?.bounds ?? .zero
        }

        present(alert, animated: true)
    }

    private func editAttachment(_ item: PathVaultItem) {
        // TODO: Implement edit attachment
        setUpMakeToast(msg: "Edit attachment: \(item.name)")
    }

    func pathVaultCell(_ cell: PathVaultCell, didDoubleTapFor item: PathVaultItem) {
        // Enter folder navigation mode
        guard item.type == .folder else { return }
        enterFolderMode(item)
    }

    // MARK: - Folder Mode
    private func enterFolderMode(_ folder: PathVaultItem) {
        currentFolderPath.append(folder)
        updateBreadcrumb()
        showFolderContents(folder)
    }

    private func exitFolderMode() {
        guard !currentFolderPath.isEmpty else { return }
        currentFolderPath.removeLast()

        if currentFolderPath.isEmpty {
            // Back to root
            reloadVaultData()
            updateBreadcrumb()
        } else {
            // Show parent folder contents
            if let parentFolder = currentFolderPath.last {
                showFolderContents(parentFolder)
            }
            updateBreadcrumb()
        }
    }

    private func updateBreadcrumb() {
        // Update breadcrumb label
        if currentFolderPath.isEmpty {
            lblBreadcrumb.text = "Path Vault"
            btnBreadcrumbBack.isHidden = true
        } else {
            let path = "Path Vault > " + currentFolderPath.map { $0.name }.joined(separator: " > ")
            lblBreadcrumb.text = path
            btnBreadcrumbBack.isHidden = false
        }
    }

    private func showFolderContents(_ folder: PathVaultItem) {
        vaultDisplayItems = folder.children.isEmpty
            ? [PathVaultItem(name: "", type: .noItems)]
            : folder.children.flatMap { $0.flattenedItems() }
        tblPathVault?.reloadData()
    }

    // MARK: - Folder/Attachment Actions
    private func addAttachmentToFolder(_ folder: PathVaultItem) {
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        let folderId = Int(folder.id.replacingOccurrences(of: "folder_", with: ""))

        let vc = AddAttachmentVC()
        vc.delegate = self
        vc.targetType = target.type
        vc.targetId = target.id
        vc.folderId = folderId

        navigationController?.pushViewController(vc, animated: true)
    }

    private func createSubfolder(in parentFolder: PathVaultItem) {
        guard let target = createPathVM.getCurrentTarget() else {
            setUpMakeToast(msg: "Please select path name")
            return
        }

        let parentFolderId = Int(parentFolder.id.replacingOccurrences(of: "folder_", with: ""))

        let vc = CreateFolderPopUpVC(nibName: "CreateFolderPopUpVC", bundle: nil)
        vc.modalPresentationStyle = .overFullScreen

        vc.onSubmit = { [weak self] result in
            guard let self = self else { return }

            self.createPathVM.createFolder(
                targetType: target.type,
                targetId: target.id,
                folderName: result.folderName,
                folderType: result.vaultTypeName,
                parentFolderId: parentFolderId,
                colorTagId: result.colorTagId
            )
        }

        present(vc, animated: false)
    }

    private func editFolder(_ folder: PathVaultItem) {
        let folderId = Int(folder.id.replacingOccurrences(of: "folder_", with: "")) ?? 0

        print("Edit Folder - ID: \(folderId), Name: \(folder.name), Type: \(folder.fileTypeLabel ?? "nil"), ColorTagId: \(folder.colorTagId ?? -1)")

        let vc = UpdateFolderPopUpVC(nibName: "UpdateFolderPopUpVC", bundle: nil)
        vc.modalPresentationStyle = .overFullScreen
        vc.folderId = folderId
        vc.folderName = folder.name
        vc.folderType = folder.fileTypeLabel ?? ""
        vc.colorTagId = folder.colorTagId

        vc.onSubmit = { [weak self] result in
            guard let self = self else { return }

            self.createPathVM.updateFolder(
                folderId: result.folderId,
                name: result.folderName,
                type: result.vaultTypeName,
                parentFolderId: nil,
                colorTagId: result.colorTagId
            )
        }

        present(vc, animated: false)
    }

    private func deleteFolder(_ folder: PathVaultItem) {
        let folderId = Int(folder.id.replacingOccurrences(of: "folder_", with: "")) ?? 0

        let vc = DeleteFolderPopUpVC(nibName: "DeleteFolderPopUpVC", bundle: nil)
        vc.modalPresentationStyle = .overFullScreen
        vc.folderId = folderId
        vc.folderName = folder.name

        vc.clickedDelete = { [weak self] in
            guard let self = self else { return }
            self.createPathVM.deleteFolder(folderId: folderId)
        }

        present(vc, animated: false)
    }

    private func viewFile(_ file: PathVaultItem) {
        guard let filePath = file.filePath, !filePath.isEmpty else {
            setUpMakeToast(msg: "File URL not available")
            return
        }

        // Open file URL in Safari or in-app browser
        if let url = URL(string: filePath) {
            // Use SFSafariViewController for in-app preview
            let safariVC = SFSafariViewController(url: url)
            safariVC.modalPresentationStyle = .fullScreen
            present(safariVC, animated: true)
        } else {
            setUpMakeToast(msg: "Invalid file URL")
        }
    }

    private func deleteAttachment(_ file: PathVaultItem) {
        let attachmentId = Int(file.id.replacingOccurrences(of: "file_", with: "")) ?? 0

        let alert = UIAlertController(
            title: "Delete File",
            message: "Are you sure you want to delete '\(file.name)'?",
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
            self.createPathVM.deleteAttachment(attachmentId: attachmentId)
        })

        present(alert, animated: true)
    }
}

extension CreatePathVC: UICollectionViewDelegate, UICollectionViewDataSource {
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 2
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if section == 0 {
            return 1
        } else {
            
            var member: [Member] = []
            if let trackDetails = self.createPathVM.pathDetails?.tracks?.first(where: { $0.id == self.createPathVM.track_id }) {
                member = trackDetails.members ?? []
            } else {
                member = self.createPathVM.pathDetails?.members ?? []
            }
            return member.count
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {

        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "MembersListCVCell", for: indexPath) as! MembersListCVCell

        if indexPath.section == 0 {

            cell.viewMainAdd.isHidden = false
            cell.viewMainMembers.isHidden = true

        } else {

            var member: Member?
            if let trackDetails = self.createPathVM.pathDetails?.tracks?.first(where: { $0.id == self.createPathVM.track_id }) {
                member = trackDetails.members?[indexPath.row]
            } else {
                member = self.createPathVM.pathDetails?.members?[indexPath.row]
            }

            cell.lblMemberFirstLetter.text = member?.name.map { String($0.prefix(2)) } ?? ""
            cell.lblMemberName.text = member?.name

            cell.viewMainAdd.isHidden = true
            cell.viewMainMembers.isHidden = false
            
            cell.tappedDelete = {
                let vc = RemoveMemberPopupVC()
                vc.modalPresentationStyle = .overFullScreen
                vc.name = member?.name ?? ""
                
                vc.clickedDelete = {
                    self.createPathVM.removeMember(userIds: member?.id ?? 0, pathId: self.createPathVM.pathId)
                }
                
                self.present(vc, animated: false)
            }
            
        }

        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        var member: [Member] = []
        if let trackDetails = self.createPathVM.pathDetails?.tracks?.first(where: { $0.id == self.createPathVM.track_id }) {
            member = trackDetails.members ?? []
        } else {
            member = self.createPathVM.pathDetails?.members ?? []
        }
        
        let vc = MemberListPopUpVC()
        vc.modalPresentationStyle = .overFullScreen
        vc.selectedMember = member
        vc.pathId = self.createPathVM.pathId
        self.present(vc, animated: false)
    }
    
    
}

extension CreatePathVC: UICollectionViewDelegateFlowLayout {
    // MARK: - Section Insets
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 10, left: 5, bottom: 0, right: 5)
    }
    // MARK: - Minimum Line Spacing (Vertical)
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 5
    }
    
    // MARK: - Minimum Interitem Spacing (Horizontal)
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 5
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        
        return CGSize(width: 70, height: 90)
    }
    
}

