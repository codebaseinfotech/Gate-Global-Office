//
//  VaultPickerVC.swift
//  Gate Global
//

import UIKit

// MARK: - Response Models

struct InternalAttachmentsResponse: Codable {
    let success: Bool
    let data: InternalVaultData?
}

struct InternalVaultData: Codable {
    let folders: [InternalVaultFolder]?
    let attachments: [InternalVaultFile]?
}

struct InternalVaultFolder: Codable {
    let id: Int
    let name: String?
    let parentId: Int?
    let fileCount: Int?
    let source: InternalVaultSource?
    let attachments: [InternalVaultFile]?
    let children: [InternalVaultFolder]?

    enum CodingKeys: String, CodingKey {
        case id, name, source, attachments, children
        case parentId = "parent_id"
        case fileCount = "file_count"
    }
}

struct InternalVaultFile: Codable {
    let id: Int
    let name: String?
    let documentName: String?
    let fileName: String?
    let mimeType: String?
    let size: Int?
    let source: InternalVaultSource?

    enum CodingKeys: String, CodingKey {
        case id, name, size, source
        case documentName = "document_name"
        case fileName = "file_name"
        case mimeType = "mime_type"
    }

    var displayName: String { documentName ?? fileName ?? name ?? "" }
}

struct InternalVaultSource: Codable {
    let level: String?
    let id: Int?
    let name: String?
}

// MARK: - Selection Model (used in UpdateStepVC)

struct VaultFileSelection {
    let id: Int
    let name: String
    let size: Int?
    let mimeType: String?
    let isFolder: Bool
}

// MARK: - Row Model

class VaultPickerRow {
    enum Kind { case folder, file }
    let kind: Kind
    let id: Int
    let name: String
    let size: Int?
    let mimeType: String?
    let sourceTag: String?      // source.name shown as chip
    var level: Int
    var isExpanded: Bool = false
    var children: [VaultPickerRow]
    let fileCount: Int
    let isFolder: Bool

    init(kind: Kind, id: Int, name: String, size: Int? = nil, mimeType: String? = nil,
         sourceTag: String? = nil, level: Int = 0,
         children: [VaultPickerRow] = [], fileCount: Int = 0, isFolder: Bool = false) {
        self.kind = kind; self.id = id; self.name = name; self.size = size
        self.mimeType = mimeType; self.sourceTag = sourceTag
        self.level = level; self.children = children
        self.fileCount = fileCount; self.isFolder = isFolder
    }
}

// MARK: - VaultPickerVC

class VaultPickerVC: UIViewController {

    var onFilesSelected: (([VaultFileSelection]) -> Void)?
    var pathId: Int?

    private var allRootRows: [VaultPickerRow] = []
    private var flatRows:    [VaultPickerRow] = []
    private var selectedIds: Set<Int> = []        // file IDs
    private var selectedFolderIds: Set<Int> = []  // folder IDs

    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }

    // UI
    private let headerView = UIView()
    private let folderIcon = UIImageView()
    private let titleLabel = UILabel()
    private let closeBtn   = UIButton(type: .system)
    private let tableView  = UITableView()
    private let footerView = UIView()
    private let countLabel = UILabel()
    private let cancelBtn  = UIButton(type: .system)
    private let confirmBtn = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        fetchFolders()
    }

    // MARK: - UI Setup

    private func setupUI() {
        headerView.backgroundColor = .white
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        if #available(iOS 13.0, *) {
            folderIcon.image = UIImage(systemName: "folder")
            folderIcon.tintColor = tealColor
        }
        folderIcon.contentMode = .scaleAspectFit
        folderIcon.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.text = "Select Files from Vault"
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textColor = .black
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 13.0, *) {
            let cfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            closeBtn.setImage(UIImage(systemName: "xmark", withConfiguration: cfg), for: .normal)
        } else {
            closeBtn.setTitle("✕", for: .normal)
        }
        closeBtn.tintColor = .darkGray
        closeBtn.addTarget(self, action: #selector(tappedClose), for: .touchUpInside)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false

        [folderIcon, titleLabel, closeBtn].forEach { headerView.addSubview($0) }

        let sepTop = makeSep()
        view.addSubview(sepTop)

        // Footer
        footerView.backgroundColor = .white
        footerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footerView)

        let sepFoot = makeSep()
        footerView.addSubview(sepFoot)

        countLabel.text = "0 item(s) selected"
        countLabel.font = .systemFont(ofSize: 12)
        countLabel.textColor = .darkGray
        countLabel.translatesAutoresizingMaskIntoConstraints = false

        cancelBtn.setTitle("Cancel", for: .normal)
        cancelBtn.setTitleColor(UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1), for: .normal)
        cancelBtn.layer.borderColor = UIColor.lightGray.cgColor
        cancelBtn.layer.borderWidth = 1
        cancelBtn.layer.cornerRadius = 20
        cancelBtn.addTarget(self, action: #selector(tappedClose), for: .touchUpInside)
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false

        confirmBtn.setTitle("✓  Confirm Selection", for: .normal)
        confirmBtn.setTitleColor(.white, for: .normal)
        confirmBtn.backgroundColor = tealColor
        confirmBtn.layer.cornerRadius = 20
        confirmBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        confirmBtn.addTarget(self, action: #selector(tappedConfirm), for: .touchUpInside)
        confirmBtn.translatesAutoresizingMaskIntoConstraints = false

        [countLabel, cancelBtn, confirmBtn, sepFoot].forEach { footerView.addSubview($0) }

        tableView.register(VaultPickerCell.self, forCellReuseIdentifier: "VaultPickerCell")
        tableView.delegate   = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 56),

            folderIcon.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            folderIcon.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            folderIcon.widthAnchor.constraint(equalToConstant: 22),
            folderIcon.heightAnchor.constraint(equalToConstant: 22),

            titleLabel.leadingAnchor.constraint(equalTo: folderIcon.trailingAnchor, constant: 8),
            titleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            closeBtn.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            closeBtn.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            closeBtn.widthAnchor.constraint(equalToConstant: 28),
            closeBtn.heightAnchor.constraint(equalToConstant: 28),

            sepTop.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            sepTop.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sepTop.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sepTop.heightAnchor.constraint(equalToConstant: 1),

            footerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            footerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerView.heightAnchor.constraint(equalToConstant: 72),

            sepFoot.topAnchor.constraint(equalTo: footerView.topAnchor),
            sepFoot.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            sepFoot.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            sepFoot.heightAnchor.constraint(equalToConstant: 1),

            countLabel.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: 16),
            countLabel.centerYAnchor.constraint(equalTo: footerView.centerYAnchor),

            cancelBtn.trailingAnchor.constraint(equalTo: confirmBtn.leadingAnchor, constant: -8),
            cancelBtn.centerYAnchor.constraint(equalTo: footerView.centerYAnchor),
            cancelBtn.widthAnchor.constraint(equalToConstant: 84),
            cancelBtn.heightAnchor.constraint(equalToConstant: 40),

            confirmBtn.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -16),
            confirmBtn.centerYAnchor.constraint(equalTo: footerView.centerYAnchor),
            confirmBtn.heightAnchor.constraint(equalToConstant: 40),
            confirmBtn.widthAnchor.constraint(equalToConstant: 164),

            tableView.topAnchor.constraint(equalTo: sepTop.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: footerView.topAnchor)
        ])
    }

    private func makeSep() -> UIView {
        let v = UIView()
        v.backgroundColor = UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }

    // MARK: - API

    private func fetchFolders() {
        guard let pid = pathId else { return }
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .internalAttachmentsSearch,
            parameters: ["path_id": pid],
            needUserToken: true,
            responseType: InternalAttachmentsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let err = error { print("VaultPicker error:", err); return }
                guard let response = response, response.success else { return }
                self.buildRows(data: response.data)
            }
        }
    }

    // MARK: - Build Rows

    private func buildRows(data: InternalVaultData?) {
        var rows: [VaultPickerRow] = []
        for folder in data?.folders     ?? [] { rows.append(buildFolderRow(folder, level: 0)) }
        for file   in data?.attachments ?? [] { rows.append(buildFileRow(file, level: 0)) }
        allRootRows = rows
        flatRows    = rows
        tableView.reloadData()
    }

    private func buildFolderRow(_ folder: InternalVaultFolder, level: Int) -> VaultPickerRow {
        var children: [VaultPickerRow] = []
        for sub  in folder.children    ?? [] { children.append(buildFolderRow(sub, level: level + 1)) }
        for file in folder.attachments ?? [] { children.append(buildFileRow(file, level: level + 1)) }
        return VaultPickerRow(
            kind: .folder, id: folder.id,
            name: folder.name ?? "",
            level: level, children: children,
            fileCount: folder.fileCount ?? folder.attachments?.count ?? 0,
            isFolder: true
        )
    }

    private func buildFileRow(_ file: InternalVaultFile, level: Int) -> VaultPickerRow {
        return VaultPickerRow(
            kind: .file, id: file.id,
            name: file.displayName,
            size: file.size, mimeType: file.mimeType,
            sourceTag: file.source?.name,
            level: level, isFolder: false
        )
    }

    // MARK: - Expand / Collapse

    private func toggleFolder(at index: Int) {
        let row = flatRows[index]
        guard row.kind == .folder else { return }

        if row.isExpanded {
            row.isExpanded = false
            let count = visibleCount(row.children)
            let start = index + 1
            flatRows.removeSubrange(start ..< start + count)
            tableView.deleteRows(at: (0..<count).map { IndexPath(row: start + $0, section: 0) }, with: .fade)
        } else {
            row.isExpanded = true
            flatRows.insert(contentsOf: row.children, at: index + 1)
            tableView.insertRows(at: (0..<row.children.count).map { IndexPath(row: index + 1 + $0, section: 0) }, with: .fade)
        }
        tableView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
    }

    private func visibleCount(_ rows: [VaultPickerRow]) -> Int {
        var n = 0
        for r in rows { n += 1; if r.isExpanded { n += visibleCount(r.children) } }
        return n
    }

    // MARK: - Actions

    @objc private func tappedClose() { dismiss(animated: true) }

    @objc private func tappedConfirm() {
        var selected: [VaultFileSelection] = []
        func collect(_ rows: [VaultPickerRow]) {
            for r in rows {
                if r.kind == .file && selectedIds.contains(r.id) {
                    selected.append(VaultFileSelection(id: r.id, name: r.name, size: r.size, mimeType: r.mimeType, isFolder: false))
                }
                collect(r.children)
            }
        }
        collect(allRootRows)
        dismiss(animated: true) { [weak self] in self?.onFilesSelected?(selected) }
    }

    private func updateCount() {
        let total = selectedIds.count
        countLabel.text = "\(total) item(s) selected"
    }

    // MARK: - Size Helper

    func formatSize(_ bytes: Int?) -> String {
        guard let b = bytes, b > 0 else { return "" }
        if b < 1024 { return "\(b) B" }
        let kb = Double(b) / 1024.0
        if kb < 1024 { return String(format: "%.1f kB", kb) }
        return String(format: "%.1f MB", kb / 1024.0)
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource

extension VaultPickerVC: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return flatRows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "VaultPickerCell", for: indexPath) as! VaultPickerCell
        let row = flatRows[indexPath.row]
        cell.configure(row: row, isChecked: selectedIds.contains(row.id),
                       tealColor: tealColor, formatSize: formatSize)
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 52 }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        let row = flatRows[indexPath.row]
        if row.kind == .folder {
            toggleFolder(at: indexPath.row)
        } else {
            if selectedIds.contains(row.id) { selectedIds.remove(row.id) }
            else { selectedIds.insert(row.id) }
            updateCount()
            tableView.reloadRows(at: [indexPath], with: .none)
        }
    }
}

// MARK: - VaultPickerCell

class VaultPickerCell: UITableViewCell {

    private let chevronView  = UIImageView()
    private let checkBox     = UIView()
    private let checkMark    = UIImageView()
    private let iconView     = UIImageView()
    private let nameLabel    = UILabel()
    private let tagLabel     = UILabel()
    private let sizeLabel    = UILabel()
    private let outerStack   = UIStackView()
    private let nameTagStack = UIStackView()
    private var leadingConstraint: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        setupViews()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setupViews() {
        // Chevron
        if #available(iOS 13.0, *) {
            chevronView.image = UIImage(systemName: "chevron.right")
            chevronView.tintColor = .darkGray
        }
        chevronView.contentMode = .scaleAspectFit
        chevronView.translatesAutoresizingMaskIntoConstraints = false
        chevronView.widthAnchor.constraint(equalToConstant: 16).isActive = true
        chevronView.heightAnchor.constraint(equalToConstant: 16).isActive = true

        // Checkbox
        checkBox.layer.cornerRadius = 4
        checkBox.layer.borderWidth = 1.5
        checkBox.layer.borderColor = UIColor.lightGray.cgColor
        checkBox.translatesAutoresizingMaskIntoConstraints = false
        checkBox.widthAnchor.constraint(equalToConstant: 20).isActive = true
        checkBox.heightAnchor.constraint(equalToConstant: 20).isActive = true

        if #available(iOS 13.0, *) {
            let cfg = UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)
            checkMark.image = UIImage(systemName: "checkmark", withConfiguration: cfg)
            checkMark.tintColor = .white
        }
        checkMark.contentMode = .scaleAspectFit
        checkMark.translatesAutoresizingMaskIntoConstraints = false
        checkBox.addSubview(checkMark)
        NSLayoutConstraint.activate([
            checkMark.centerXAnchor.constraint(equalTo: checkBox.centerXAnchor),
            checkMark.centerYAnchor.constraint(equalTo: checkBox.centerYAnchor),
            checkMark.widthAnchor.constraint(equalToConstant: 12),
            checkMark.heightAnchor.constraint(equalToConstant: 12)
        ])

        // Icon
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 22).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 22).isActive = true

        // Name + tag
        nameTagStack.axis = .horizontal
        nameTagStack.spacing = 6
        nameTagStack.alignment = .center

        nameLabel.font = .systemFont(ofSize: 14)
        nameLabel.textColor = .black
        nameLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        tagLabel.font = .systemFont(ofSize: 10, weight: .medium)
        tagLabel.layer.cornerRadius = 8
        tagLabel.clipsToBounds = true
        tagLabel.textAlignment = .center

        nameTagStack.addArrangedSubview(nameLabel)
        nameTagStack.addArrangedSubview(tagLabel)

        // Size
        sizeLabel.font = .systemFont(ofSize: 12)
        sizeLabel.textColor = .darkGray
        sizeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        sizeLabel.setContentHuggingPriority(.required, for: .horizontal)

        // Outer stack
        outerStack.axis = .horizontal
        outerStack.spacing = 8
        outerStack.alignment = .center
        outerStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(outerStack)

        outerStack.addArrangedSubview(chevronView)
        outerStack.addArrangedSubview(checkBox)
        outerStack.addArrangedSubview(iconView)
        outerStack.addArrangedSubview(nameTagStack)
        outerStack.addArrangedSubview(sizeLabel)

        leadingConstraint = outerStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16)
        NSLayoutConstraint.activate([
            leadingConstraint,
            outerStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            outerStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            outerStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4)
        ])
    }

    func configure(row: VaultPickerRow, isChecked: Bool, tealColor: UIColor, formatSize: (Int?) -> String) {
        leadingConstraint.constant = 16 + CGFloat(row.level) * 20

        if row.kind == .folder {
            chevronView.isHidden = false
            checkBox.isHidden    = true
            nameLabel.text = row.name
            tagLabel.isHidden = true

            if #available(iOS 13.0, *) {
                iconView.image     = UIImage(systemName: "folder.fill")
                iconView.tintColor = .systemYellow
                UIView.animate(withDuration: 0.15) {
                    self.chevronView.transform = CGAffineTransform(rotationAngle: row.isExpanded ? .pi / 2 : 0)
                }
            }

            let count = row.fileCount
            sizeLabel.text = count == 1 ? "1 file" : "\(count) files"
            contentView.backgroundColor = .white

        } else {
            chevronView.isHidden = true
            checkBox.isHidden    = false
            nameLabel.text = row.name

            if #available(iOS 13.0, *) {
                if let mime = row.mimeType, mime.contains("pdf") {
                    iconView.image = UIImage(systemName: "doc.richtext.fill"); iconView.tintColor = .systemRed
                } else if let mime = row.mimeType, mime.contains("image") {
                    iconView.image = UIImage(systemName: "photo.fill"); iconView.tintColor = .systemBlue
                } else {
                    iconView.image = UIImage(systemName: "doc.fill"); iconView.tintColor = .systemBlue
                }
            }

            if let tag = row.sourceTag, !tag.isEmpty {
                tagLabel.isHidden = false
                tagLabel.text = "  \(tag)  "
                tagLabel.textColor = tealColor
                tagLabel.backgroundColor = tealColor.withAlphaComponent(0.12)
            } else {
                tagLabel.isHidden = true
            }

            checkBox.layer.borderColor = isChecked ? tealColor.cgColor : UIColor.lightGray.cgColor
            checkBox.backgroundColor  = isChecked ? tealColor : .clear
            checkMark.isHidden = !isChecked

            sizeLabel.text = formatSize(row.size)
            contentView.backgroundColor = isChecked ? tealColor.withAlphaComponent(0.08) : .white
        }
    }
}
