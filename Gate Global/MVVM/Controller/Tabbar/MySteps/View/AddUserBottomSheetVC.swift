//
//  AddUserBottomSheetVC.swift
//  Gate Global
//

import UIKit

class AddUserBottomSheetVC: UIViewController {

    // MARK: - Callbacks
    var onUsersSelected: (([MemberUser]) -> Void)?
    var preSelectedUserIds: [Int] = []

    // MARK: - ViewModel
    private let memberListVM = MemberListVM()
    private var selectedIndexPaths: [IndexPath] = []

    // MARK: - UI
    private let headerView = UIView()
    private let titleLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let searchField = UITextField()
    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 14
        layout.sectionInset = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        return UICollectionView(frame: .zero, collectionViewLayout: layout)
    }()
    private let addButton = UIButton(type: .system)
    private let emptyLabel = UILabel()
    private let emailField = UITextField()
    private let emailAddBtn = UIButton(type: .system)

    private var filteredMembers: [MemberUser] = []
    private var searchText: String = ""

    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.95, green: 0.76, blue: 0.18, alpha: 1.0) }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        setupCollectionView()
        loadUsers()
    }

    // MARK: - UI Setup
    private func setupUI() {
        // Header (teal background)
        headerView.backgroundColor = tealColor
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        titleLabel.text = "Add user"
        titleLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(titleLabel)

        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.addTarget(self, action: #selector(tappedClose), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(closeButton)

        // Search field
        searchField.placeholder = "Search user..."
        searchField.borderStyle = .roundedRect
        searchField.font = .systemFont(ofSize: 14)
        searchField.backgroundColor = UIColor(red: 0.96, green: 0.96, blue: 0.96, alpha: 1)
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchField)

        // Collection view
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        // Empty label
        emptyLabel.text = "No users found"
        emptyLabel.font = .systemFont(ofSize: 14)
        emptyLabel.textColor = .gray
        emptyLabel.textAlignment = .center
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)

        // "Or invite by email" divider row
        let dividerRow = buildEmailDivider()
        view.addSubview(dividerRow)

        // Email input + Add button row
        emailField.placeholder = "Enter email address"
        emailField.borderStyle = .roundedRect
        emailField.font = .systemFont(ofSize: 14)
        emailField.keyboardType = .emailAddress
        emailField.autocapitalizationType = .none
        emailField.backgroundColor = UIColor(red: 0.96, green: 0.96, blue: 0.96, alpha: 1)
        emailField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emailField)

        emailAddBtn.setTitle("+ Add", for: .normal)
        emailAddBtn.setTitleColor(UIColor(red: 0.37, green: 0.33, blue: 0.13, alpha: 1), for: .normal)
        emailAddBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        emailAddBtn.backgroundColor = goldColor
        emailAddBtn.layer.cornerRadius = 20
        emailAddBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
        emailAddBtn.addTarget(self, action: #selector(tappedEmailAdd), for: .touchUpInside)
        emailAddBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emailAddBtn)

        // Bottom separator
        let sep = UIView()
        sep.backgroundColor = UIColor(white: 0.9, alpha: 1)
        sep.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sep)

        // Add button
        addButton.setTitle("Add", for: .normal)
        addButton.setTitleColor(.white, for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        addButton.backgroundColor = goldColor
        addButton.layer.cornerRadius = 24
        addButton.addTarget(self, action: #selector(tappedAdd), for: .touchUpInside)
        addButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(addButton)

        NSLayoutConstraint.activate([
            // Header
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 56),

            titleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            closeButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            closeButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 32),
            closeButton.heightAnchor.constraint(equalToConstant: 32),

            // Search
            searchField.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 12),
            searchField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            searchField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            searchField.heightAnchor.constraint(equalToConstant: 40),

            // Collection
            collectionView.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 4),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: dividerRow.topAnchor, constant: -4),

            emptyLabel.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),

            // "Or invite by email" divider
            dividerRow.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dividerRow.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dividerRow.bottomAnchor.constraint(equalTo: emailField.topAnchor, constant: -10),
            dividerRow.heightAnchor.constraint(equalToConstant: 20),

            // Email row
            emailField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            emailField.trailingAnchor.constraint(equalTo: emailAddBtn.leadingAnchor, constant: -8),
            emailField.heightAnchor.constraint(equalToConstant: 40),
            emailField.bottomAnchor.constraint(equalTo: sep.topAnchor, constant: -12),

            emailAddBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            emailAddBtn.centerYAnchor.constraint(equalTo: emailField.centerYAnchor),
            emailAddBtn.heightAnchor.constraint(equalToConstant: 40),

            sep.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sep.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sep.heightAnchor.constraint(equalToConstant: 1),
            sep.bottomAnchor.constraint(equalTo: addButton.topAnchor, constant: -12),

            // Add button
            addButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            addButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            addButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            addButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    private func buildEmailDivider() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let leftLine = UIView()
        leftLine.backgroundColor = UIColor(white: 0.85, alpha: 1)
        leftLine.translatesAutoresizingMaskIntoConstraints = false

        let rightLine = UIView()
        rightLine.backgroundColor = UIColor(white: 0.85, alpha: 1)
        rightLine.translatesAutoresizingMaskIntoConstraints = false

        let lbl = UILabel()
        lbl.text = "Or invite by email"
        lbl.font = .systemFont(ofSize: 12)
        lbl.textColor = .gray
        lbl.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(leftLine)
        container.addSubview(lbl)
        container.addSubview(rightLine)
        NSLayoutConstraint.activate([
            lbl.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            lbl.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            leftLine.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            leftLine.trailingAnchor.constraint(equalTo: lbl.leadingAnchor, constant: -8),
            leftLine.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            leftLine.heightAnchor.constraint(equalToConstant: 1),
            rightLine.leadingAnchor.constraint(equalTo: lbl.trailingAnchor, constant: 8),
            rightLine.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            rightLine.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            rightLine.heightAnchor.constraint(equalToConstant: 1)
        ])
        return container
    }

    private func setupCollectionView() {
        collectionView.backgroundColor = .white
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(UserCircleCell.self, forCellWithReuseIdentifier: UserCircleCell.reuseId)
    }

    // MARK: - Load Users
    private func loadUsers() {
        memberListVM.getMemberList()
        memberListVM.successMemberList = { [weak self] in
            guard let self = self else { return }
            self.filteredMembers = self.memberListVM.membersList
            // Pre-select
            for (index, member) in self.memberListVM.membersList.enumerated() {
                if self.preSelectedUserIds.contains(where: { $0 == member.userId }) {
                    self.selectedIndexPaths.append(IndexPath(row: index, section: 0))
                }
            }
            DispatchQueue.main.async {
                self.collectionView.reloadData()
                self.updateEmptyState()
                self.updateTitle()
            }
        }
        memberListVM.failureMemberList = { [weak self] msg in
            DispatchQueue.main.async { self?.showToast(msg) }
        }
    }

    // MARK: - Actions
    @objc private func tappedClose() {
        dismiss(animated: true)
    }

    @objc private func tappedEmailAdd() {
        guard let email = emailField.text, !email.isEmpty, email.contains("@") else {
            showToast("Enter a valid email address")
            return
        }
        emailField.text = ""
        emailField.resignFirstResponder()
        // Create a synthetic MemberUser-like callback via email
        // We pass the email back as a special external email via onUsersSelected with userId = -1
        // The caller (CreateEventVC) already handles externalEmails separately,
        // so just show a toast here — external email is managed in the main form.
        showToast("Add email \"\(email)\" in the External Users field below")
    }

    @objc private func tappedAdd() {
        let selected = selectedIndexPaths.compactMap { ip -> MemberUser? in
            guard ip.row < filteredMembers.count else { return nil }
            return filteredMembers[ip.row]
        }
        onUsersSelected?(selected)
        dismiss(animated: true)
    }

    @objc private func searchChanged() {
        searchText = searchField.text ?? ""
        if searchText.isEmpty {
            filteredMembers = memberListVM.membersList
            // remap selectedIndexPaths to full list
            selectedIndexPaths = selectedIndexPaths.compactMap { ip in
                guard ip.row < filteredMembers.count else { return nil }
                return ip
            }
        } else {
            let query = searchText.lowercased()
            filteredMembers = memberListVM.membersList.filter {
                ($0.name ?? "").lowercased().contains(query) ||
                ($0.email ?? "").lowercased().contains(query)
            }
            selectedIndexPaths = []
            for (index, member) in filteredMembers.enumerated() {
                if preSelectedUserIds.contains(where: { $0 == member.userId }) {
                    selectedIndexPaths.append(IndexPath(row: index, section: 0))
                }
            }
        }
        collectionView.reloadData()
        updateEmptyState()
    }

    private func updateEmptyState() {
        emptyLabel.isHidden = !filteredMembers.isEmpty
    }

    private func updateTitle() {
        // Title stays as "Add user" — no count shown (matches Android)
    }

    private func showToast(_ msg: String) {
        let toast = UILabel()
        toast.text = msg
        toast.textColor = .white
        toast.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        toast.textAlignment = .center
        toast.layer.cornerRadius = 16
        toast.clipsToBounds = true
        toast.font = .systemFont(ofSize: 13)
        toast.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toast)
        NSLayoutConstraint.activate([
            toast.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            toast.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            toast.bottomAnchor.constraint(equalTo: addButton.topAnchor, constant: -8),
            toast.heightAnchor.constraint(equalToConstant: 36)
        ])
        UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut) { toast.alpha = 0 } completion: { _ in toast.removeFromSuperview() }
    }
}

// MARK: - UICollectionViewDelegate / DataSource
extension AddUserBottomSheetVC: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return filteredMembers.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: UserCircleCell.reuseId, for: indexPath) as! UserCircleCell
        let member = filteredMembers[indexPath.row]
        let isSelected = selectedIndexPaths.contains(indexPath)
        cell.configure(member: member, isSelected: isSelected)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let idx = selectedIndexPaths.firstIndex(of: indexPath) {
            selectedIndexPaths.remove(at: idx)
        } else {
            selectedIndexPaths.append(indexPath)
        }
        collectionView.reloadItems(at: [indexPath])
        updateTitle()
    }
}

// MARK: - UICollectionViewDelegateFlowLayout
extension AddUserBottomSheetVC: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let cols: CGFloat = 3
        let spacing: CGFloat = 10
        let insets: CGFloat = 32
        let width = (collectionView.frame.width - insets - spacing * (cols - 1)) / cols
        return CGSize(width: width, height: 80)
    }
}

// MARK: - UserCircleCell
class UserCircleCell: UICollectionViewCell {

    static let reuseId = "UserCircleCell"

    private let circleView = UIView()
    private let initialsLabel = UILabel()
    private let nameLabel = UILabel()
    private let checkView = UIView()
    private let checkLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        circleView.layer.cornerRadius = 24
        circleView.backgroundColor = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0)
        circleView.translatesAutoresizingMaskIntoConstraints = false

        initialsLabel.textColor = .white
        initialsLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        initialsLabel.textAlignment = .center
        initialsLabel.translatesAutoresizingMaskIntoConstraints = false

        nameLabel.font = .systemFont(ofSize: 10)
        nameLabel.textAlignment = .center
        nameLabel.textColor = .darkText
        nameLabel.numberOfLines = 1
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        checkView.backgroundColor = UIColor(red: 0.95, green: 0.76, blue: 0.18, alpha: 1.0)
        checkView.layer.cornerRadius = 9
        checkView.isHidden = true
        checkView.translatesAutoresizingMaskIntoConstraints = false

        checkLabel.text = "✓"
        checkLabel.font = .systemFont(ofSize: 10, weight: .bold)
        checkLabel.textColor = .white
        checkLabel.textAlignment = .center
        checkLabel.translatesAutoresizingMaskIntoConstraints = false

        checkView.addSubview(checkLabel)
        circleView.addSubview(initialsLabel)
        circleView.addSubview(checkView)
        contentView.addSubview(circleView)
        contentView.addSubview(nameLabel)

        NSLayoutConstraint.activate([
            circleView.topAnchor.constraint(equalTo: contentView.topAnchor),
            circleView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            circleView.widthAnchor.constraint(equalToConstant: 48),
            circleView.heightAnchor.constraint(equalToConstant: 48),

            initialsLabel.centerXAnchor.constraint(equalTo: circleView.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: circleView.centerYAnchor),

            checkView.bottomAnchor.constraint(equalTo: circleView.bottomAnchor, constant: 2),
            checkView.trailingAnchor.constraint(equalTo: circleView.trailingAnchor, constant: 2),
            checkView.widthAnchor.constraint(equalToConstant: 18),
            checkView.heightAnchor.constraint(equalToConstant: 18),

            checkLabel.centerXAnchor.constraint(equalTo: checkView.centerXAnchor),
            checkLabel.centerYAnchor.constraint(equalTo: checkView.centerYAnchor),

            nameLabel.topAnchor.constraint(equalTo: circleView.bottomAnchor, constant: 4),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            nameLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }

    func configure(member: MemberUser, isSelected: Bool) {
        initialsLabel.text = String((member.name ?? "?").prefix(2)).uppercased()
        nameLabel.text = (member.name ?? "").components(separatedBy: " ").first ?? ""
        // Show gold ring border when selected; no filled badge
        checkView.isHidden = true
        circleView.layer.borderWidth = isSelected ? 2.5 : 0
        circleView.layer.borderColor = UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0).cgColor
    }
}
