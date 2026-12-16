//
//  AddUserBottomSheetVC.swift
//  Gate Global
//

import UIKit

class AddUserBottomSheetVC: UIViewController {

    // MARK: - Callbacks
    var onUsersSelected: (([MemberUser], [String]) -> Void)?
    var preSelectedUserIds: [Int] = []
    var preAddedEmails: [String] = []

    // MARK: - Scope (for event-scoped user list)
    var scopePathId: Int?
    var scopeTrackId: Int?
    var scopeDestinationId: Int?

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
    private let addButton = UIButton(type: .custom)
    private let emptyLabel = UILabel()
    private let emailField = UITextField()
    private let emailAddBtn = UIButton(type: .system)

    private var filteredMembers: [MemberUser] = []
    private var searchText: String = ""
    private var addedEmails: [String] = []
    private let emailChipsStack = UIStackView()
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    private var collectionViewHeightConstraint: NSLayoutConstraint!
    private lazy var dividerRow: UIView = buildEmailDivider()

    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }
    private var goldColor: UIColor { UIColor(red: 0.95, green: 0.76, blue: 0.18, alpha: 1.0) }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        setupCollectionView()
        loadUsers()
        addedEmails = preAddedEmails
        if !addedEmails.isEmpty { rebuildChipRows() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        collectionView.collectionViewLayout.invalidateLayout()
        updateCollectionHeight()
    }

    private func updateCollectionHeight() {
        guard collectionViewHeightConstraint != nil else { return }
        collectionView.layoutIfNeeded()
        let content = collectionView.contentSize.height
        let newH = content > 0 ? content : (filteredMembers.isEmpty ? 60 : 150)
        guard abs(collectionViewHeightConstraint.constant - newH) > 1 else { return }
        collectionViewHeightConstraint.constant = newH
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

        loadingIndicator.hidesWhenStopped = true
        loadingIndicator.color = .gray
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingIndicator)

        // "Or invite by email" divider row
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
        emailAddBtn.layer.borderWidth = 0
        emailAddBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        emailAddBtn.setContentHuggingPriority(.required, for: .horizontal)
        emailAddBtn.setContentCompressionResistancePriority(.required, for: .horizontal)
        emailAddBtn.addTarget(self, action: #selector(tappedEmailAdd), for: .touchUpInside)
        emailAddBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emailAddBtn)

        emailField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        emailField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        // Email chips stack (shown below the email input row)
        emailChipsStack.axis = .vertical
        emailChipsStack.spacing = 8
        emailChipsStack.alignment = .fill
        emailChipsStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emailChipsStack)

        // Bottom separator
        let sep = UIView()
        sep.backgroundColor = UIColor(white: 0.9, alpha: 1)
        sep.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sep)

        // Add button
        addButton.setTitle("Add", for: .normal)
        addButton.setTitleColor(UIColor(red: 0.37, green: 0.33, blue: 0.13, alpha: 1), for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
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

            loadingIndicator.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),

            // "Or invite by email" divider
            dividerRow.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dividerRow.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dividerRow.bottomAnchor.constraint(equalTo: emailField.topAnchor, constant: -10),
            dividerRow.heightAnchor.constraint(equalToConstant: 20),

            // Email row
            emailField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            emailField.trailingAnchor.constraint(equalTo: emailAddBtn.leadingAnchor, constant: -8),
            emailField.heightAnchor.constraint(equalToConstant: 44),
            emailField.bottomAnchor.constraint(equalTo: emailChipsStack.topAnchor, constant: -8),

            emailAddBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            emailAddBtn.centerYAnchor.constraint(equalTo: emailField.centerYAnchor),
            emailAddBtn.heightAnchor.constraint(equalToConstant: 44),

            // Chips stack
            emailChipsStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            emailChipsStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            emailChipsStack.bottomAnchor.constraint(equalTo: sep.topAnchor, constant: -8),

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
    private func loadUsers(search: String? = nil) {
        DispatchQueue.main.async {
            self.loadingIndicator.startAnimating()
            self.emptyLabel.isHidden = true
        }
        memberListVM.successMemberList = { [weak self] in
            guard let self = self else { return }
            self.filteredMembers = self.memberListVM.membersList
            self.selectedIndexPaths = []
            for (index, member) in self.memberListVM.membersList.enumerated() {
                if self.preSelectedUserIds.contains(where: { $0 == member.userId }) {
                    self.selectedIndexPaths.append(IndexPath(row: index, section: 0))
                }
            }
            DispatchQueue.main.async {
                self.loadingIndicator.stopAnimating()
                self.collectionView.reloadData()
                self.collectionView.layoutIfNeeded()
                self.updateEmptyState()
                self.updateTitle()
                self.updateCollectionHeight()
            }
        }
        memberListVM.failureMemberList = { [weak self] msg in
            DispatchQueue.main.async {
                self?.loadingIndicator.stopAnimating()
                self?.updateEmptyState()
                self?.showToast(msg)
            }
        }
        memberListVM.getEventScopeUsers(
            pathId: scopePathId,
            trackId: scopeTrackId,
            destinationId: scopeDestinationId,
            search: search
        )
    }

    // MARK: - Actions
    @objc private func tappedClose() {
        dismiss(animated: true)
    }

    @discardableResult
    private func isValidEmail(_ email: String) -> Bool {
        let regex = "[A-Z0-9a-z._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: email)
    }

    @objc private func tappedEmailAdd() {
        let email = (emailField.text ?? "").trimmingCharacters(in: .whitespaces)
        guard !email.isEmpty else {
            showToast("Please enter an email address")
            return
        }
        guard isValidEmail(email) else {
            showToast("Please enter a valid email address")
            return
        }
        guard !addedEmails.contains(where: { $0.lowercased() == email.lowercased() }) else {
            showToast("Email already added")
            emailField.text = ""
            return
        }
        addedEmails.append(email)
        emailField.text = ""
        emailField.resignFirstResponder()
        addEmailChip(email)
    }

    private func addEmailChip(_ email: String) {
        rebuildChipRows()
    }

    private func rebuildChipRows() {
        emailChipsStack.arrangedSubviews.forEach {
            emailChipsStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        var i = 0
        while i < addedEmails.count {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 8
            row.alignment = .center
            row.distribution = .fillEqually

            row.addArrangedSubview(makeChipView(email: addedEmails[i]))
            i += 1

            if i < addedEmails.count {
                row.addArrangedSubview(makeChipView(email: addedEmails[i]))
                i += 1
            } else {
                row.addArrangedSubview(UIView()) // invisible spacer for odd chip
            }

            emailChipsStack.addArrangedSubview(row)
        }
    }

    private func makeChipView(email: String) -> UIView {
        let chip = UIView()
        chip.backgroundColor = UIColor(red: 0.918, green: 0.953, blue: 0.992, alpha: 1)
        chip.layer.cornerRadius = 18
        chip.layer.borderWidth = 1
        chip.layer.borderColor = UIColor(red: 0.773, green: 0.859, blue: 0.953, alpha: 1).cgColor
        chip.translatesAutoresizingMaskIntoConstraints = false
        chip.heightAnchor.constraint(equalToConstant: 36).isActive = true

        let lbl = UILabel()
        lbl.text = email
        lbl.font = .systemFont(ofSize: 12)
        lbl.textColor = UIColor(red: 0.118, green: 0.227, blue: 0.541, alpha: 1)
        lbl.lineBreakMode = .byTruncatingMiddle
        lbl.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(lbl)

        let xBtn = UIButton(type: .custom)
        xBtn.backgroundColor = UIColor(red: 0.839, green: 0.267, blue: 0.247, alpha: 1)
        xBtn.layer.cornerRadius = 10
        let xConf = UIImage.SymbolConfiguration(pointSize: 8, weight: .bold)
        xBtn.setImage(UIImage(systemName: "xmark", withConfiguration: xConf), for: .normal)
        xBtn.tintColor = .white
        xBtn.accessibilityIdentifier = email
        xBtn.addTarget(self, action: #selector(removeEmailChipTapped(_:)), for: .touchUpInside)
        xBtn.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(xBtn)

        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 10),
            lbl.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            lbl.trailingAnchor.constraint(equalTo: xBtn.leadingAnchor, constant: -4),
            xBtn.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -8),
            xBtn.centerYAnchor.constraint(equalTo: chip.centerYAnchor),
            xBtn.widthAnchor.constraint(equalToConstant: 20),
            xBtn.heightAnchor.constraint(equalToConstant: 20)
        ])
        return chip
    }

    @objc private func removeEmailChipTapped(_ sender: UIButton) {
        guard let email = sender.accessibilityIdentifier else { return }
        addedEmails.removeAll { $0 == email }
        rebuildChipRows()
    }

    @objc private func tappedAdd() {
        // If email field has pending text, validate and add it first
        let pendingEmail = (emailField.text ?? "").trimmingCharacters(in: .whitespaces)
        if !pendingEmail.isEmpty {
            guard isValidEmail(pendingEmail) else {
                showToast("Please enter a valid email address")
                return
            }
            if !addedEmails.contains(where: { $0.lowercased() == pendingEmail.lowercased() }) {
                addedEmails.append(pendingEmail)
                addEmailChip(pendingEmail)
            }
            emailField.text = ""
            emailField.resignFirstResponder()
        }
        guard !selectedIndexPaths.isEmpty || !addedEmails.isEmpty else {
            showToast("Please select at least one user or add an email")
            return
        }
        let selected = selectedIndexPaths.compactMap { ip -> MemberUser? in
            guard ip.row < filteredMembers.count else { return nil }
            return filteredMembers[ip.row]
        }
        onUsersSelected?(selected, addedEmails)
        dismiss(animated: true)
    }

    private var searchDebounceTimer: Timer?

    @objc private func searchChanged() {
        searchText = searchField.text ?? ""
        searchDebounceTimer?.invalidate()
        searchDebounceTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            self?.loadUsers(search: self?.searchText)
        }
    }

    private func updateEmptyState() {
        emptyLabel.isHidden = !filteredMembers.isEmpty
    }

    private func updateTitle() {
        let count = selectedIndexPaths.count
        titleLabel.text = count > 0 ? "Add user (\(count) selected)" : "Add user"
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
        let totalWidth = collectionView.bounds.width > 0 ? collectionView.bounds.width : UIScreen.main.bounds.width
        let width = (totalWidth - insets - spacing * (cols - 1)) / cols
        return CGSize(width: width, height: 110)
    }
}

// MARK: - UserCircleCell
class UserCircleCell: UICollectionViewCell {

    static let reuseId = "UserCircleCell"

    private let circleView = UIView()
    private let initialsLabel = UILabel()
    private let nameLabel = UILabel()
    private let checkView = UIView()
    private let checkLabel = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        circleView.layer.cornerRadius = 36
        circleView.backgroundColor = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0)
        circleView.translatesAutoresizingMaskIntoConstraints = false

        initialsLabel.textColor = .white
        initialsLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        initialsLabel.textAlignment = .center
        initialsLabel.translatesAutoresizingMaskIntoConstraints = false

        nameLabel.font = .systemFont(ofSize: 11)
        nameLabel.textAlignment = .center
        nameLabel.textColor = UIColor(red: 0.13, green: 0.13, blue: 0.13, alpha: 1)
        nameLabel.numberOfLines = 1
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        checkView.backgroundColor = UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0)
        checkView.layer.cornerRadius = 11
        checkView.isHidden = true
        checkView.translatesAutoresizingMaskIntoConstraints = false

        let conf = UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)
        checkLabel.image = UIImage(systemName: "checkmark", withConfiguration: conf)
        checkLabel.tintColor = .white
        checkLabel.contentMode = .scaleAspectFit
        checkLabel.translatesAutoresizingMaskIntoConstraints = false

        checkView.addSubview(checkLabel)
        circleView.addSubview(initialsLabel)
        circleView.addSubview(checkView)
        contentView.addSubview(circleView)
        contentView.addSubview(nameLabel)

        NSLayoutConstraint.activate([
            circleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            circleView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            circleView.widthAnchor.constraint(equalToConstant: 72),
            circleView.heightAnchor.constraint(equalToConstant: 72),

            initialsLabel.centerXAnchor.constraint(equalTo: circleView.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: circleView.centerYAnchor),

            checkView.topAnchor.constraint(equalTo: circleView.topAnchor, constant: -2),
            checkView.trailingAnchor.constraint(equalTo: circleView.trailingAnchor, constant: 2),
            checkView.widthAnchor.constraint(equalToConstant: 22),
            checkView.heightAnchor.constraint(equalToConstant: 22),

            checkLabel.centerXAnchor.constraint(equalTo: checkView.centerXAnchor),
            checkLabel.centerYAnchor.constraint(equalTo: checkView.centerYAnchor),
            checkLabel.widthAnchor.constraint(equalToConstant: 12),
            checkLabel.heightAnchor.constraint(equalToConstant: 12),

            nameLabel.topAnchor.constraint(equalTo: circleView.bottomAnchor, constant: 6),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            nameLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }

    func configure(member: MemberUser, isSelected: Bool) {
        // First letter of each word, take 2 — matches Android
        let initials = (member.name ?? "?")
            .split(separator: " ").compactMap { $0.first.map { String($0) } }.prefix(2).joined().uppercased()
        initialsLabel.text = initials.isEmpty ? "?" : initials
        nameLabel.text = member.name ?? ""
        // Gold ring border when selected (matches Android selection indicator)
        circleView.layer.borderWidth = isSelected ? 2.5 : 0
        circleView.layer.borderColor = UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1.0).cgColor
        checkView.isHidden = !isSelected
    }
}
