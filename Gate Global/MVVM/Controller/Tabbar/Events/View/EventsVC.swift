//
//  EventsVC.swift
//  Gate Global
//

import UIKit

class EventsVC: UIViewController {

    // MARK: - ViewModel
    private let viewModel = EventsVM()
    private var allEvents: [EventItem] = []
    private var searchTimer: Timer?

    // MARK: - Screen background
    private let screenBg = UIColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0)

    // MARK: - Header
    private let headerBgView = UIView()
    private let headerContentView = UIView()
    private let imgProfile = UIView()          // teal circle with initials
    private let lblUserInitials = UILabel()
    private let lblWelcome = UILabel()
    private let notifIconView = UIView()
    private let menuIconView = UIView()
    private let btnNotif = UIButton(type: .system)
    private let btnMenu = UIButton(type: .system)

    // MARK: - Search + filter bar
    private let searchBarView = UIView()
    private let searchBox = UIView()
    private let tfSearch = UITextField()
    private let imgSearchIcon = UIImageView()
    private let filterView = UIView()
    private let imgFilterIcon = UIImageView()
    private let lblFilter = UILabel()
    private let btnFilterTap = UIButton(type: .system)

    // MARK: - Title
    private let lblEventsTitle = UILabel()
    private let btnCalendar = UIButton(type: .system)

    // MARK: - Table
    private let tableView = UITableView()
    private let lblNoEvents = UILabel()

    // MARK: - Tab bar
    private let tabBarContainer = UIView()
    private var tabIcons: [UIImageView] = []
    private var tabLabels: [UILabel] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = screenBg
        setupHeader()
        setupSearchBar()
        setupTitle()
        setupTable()
        setupTabBar()
        setupConstraints()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        highlightActiveTab(index: 1)
        if let user = GGUtilites.getCurrentUser() {
            let name = user.firstName ?? ""
            lblWelcome.text = name.isEmpty ? "Welcome back!" : "Welcome back \(name)!"
            let initials = [user.firstName, user.lastName]
                .compactMap { $0?.first.map { String($0).uppercased() } }
                .joined()
            lblUserInitials.text = initials.isEmpty ? "?" : initials
        }
        viewModel.fetchEvents()
    }

    private func highlightActiveTab(index: Int) {
        let gold = UIColor(named: "primary_light_color") ?? UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1)
        let white = UIColor.white
        for i in 0..<tabLabels.count {
            let active = i == index
            tabLabels[i].textColor = active ? gold : white
            tabIcons[i].tintColor  = active ? gold : white
        }
    }

    // MARK: - Setup

    private func setupHeader() {
        let teal = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0)

        // Gray background strip
        headerBgView.backgroundColor = UIColor(red: 0.831, green: 0.831, blue: 0.831, alpha: 1)
        headerBgView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerBgView)

        // Header content
        headerContentView.backgroundColor = UIColor(red: 0.831, green: 0.831, blue: 0.831, alpha: 1)
        headerContentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerContentView)

        // Hamburger menu icon — LEFT
        menuIconView.backgroundColor = .clear
        menuIconView.translatesAutoresizingMaskIntoConstraints = false
        headerContentView.addSubview(menuIconView)

        let imgMenu = UIImageView(image: UIImage(named: "ic_menubar"))
        imgMenu.contentMode = .scaleAspectFit
        imgMenu.translatesAutoresizingMaskIntoConstraints = false
        menuIconView.addSubview(imgMenu)

        btnMenu.addTarget(self, action: #selector(tappedSideMenu), for: .touchUpInside)
        btnMenu.translatesAutoresizingMaskIntoConstraints = false
        menuIconView.addSubview(btnMenu)

        // User initials circle (like Android "KS" circle)
        imgProfile.backgroundColor = teal
        imgProfile.layer.cornerRadius = 18
        imgProfile.layer.masksToBounds = true
        imgProfile.translatesAutoresizingMaskIntoConstraints = false
        headerContentView.addSubview(imgProfile)

        lblUserInitials.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        lblUserInitials.textColor = .white
        lblUserInitials.textAlignment = .center
        lblUserInitials.translatesAutoresizingMaskIntoConstraints = false
        imgProfile.addSubview(lblUserInitials)

        // Welcome label
        lblWelcome.text = "Welcome back!"
        lblWelcome.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        lblWelcome.textColor = UIColor(named: "primary_color") ?? .darkGray
        lblWelcome.translatesAutoresizingMaskIntoConstraints = false
        headerContentView.addSubview(lblWelcome)

        // Notification icon — RIGHT
        notifIconView.backgroundColor = .clear
        notifIconView.translatesAutoresizingMaskIntoConstraints = false
        headerContentView.addSubview(notifIconView)

        let imgNotif = UIImageView(image: UIImage(named: "ic_notification"))
        imgNotif.contentMode = .scaleAspectFit
        imgNotif.translatesAutoresizingMaskIntoConstraints = false
        notifIconView.addSubview(imgNotif)

        btnNotif.translatesAutoresizingMaskIntoConstraints = false
        notifIconView.addSubview(btnNotif)

        NSLayoutConstraint.activate([
            // Menu icon — LEFT
            menuIconView.leadingAnchor.constraint(equalTo: headerContentView.leadingAnchor, constant: 15),
            menuIconView.centerYAnchor.constraint(equalTo: headerContentView.centerYAnchor),
            menuIconView.widthAnchor.constraint(equalToConstant: 30),
            menuIconView.heightAnchor.constraint(equalToConstant: 30),
            imgMenu.centerXAnchor.constraint(equalTo: menuIconView.centerXAnchor),
            imgMenu.centerYAnchor.constraint(equalTo: menuIconView.centerYAnchor),
            imgMenu.widthAnchor.constraint(equalToConstant: 22),
            imgMenu.heightAnchor.constraint(equalToConstant: 22),
            btnMenu.topAnchor.constraint(equalTo: menuIconView.topAnchor),
            btnMenu.leadingAnchor.constraint(equalTo: menuIconView.leadingAnchor),
            btnMenu.trailingAnchor.constraint(equalTo: menuIconView.trailingAnchor),
            btnMenu.bottomAnchor.constraint(equalTo: menuIconView.bottomAnchor),

            // User initials circle
            imgProfile.leadingAnchor.constraint(equalTo: menuIconView.trailingAnchor, constant: 10),
            imgProfile.centerYAnchor.constraint(equalTo: headerContentView.centerYAnchor),
            imgProfile.widthAnchor.constraint(equalToConstant: 36),
            imgProfile.heightAnchor.constraint(equalToConstant: 36),
            lblUserInitials.centerXAnchor.constraint(equalTo: imgProfile.centerXAnchor),
            lblUserInitials.centerYAnchor.constraint(equalTo: imgProfile.centerYAnchor),

            // Welcome label
            lblWelcome.leadingAnchor.constraint(equalTo: imgProfile.trailingAnchor, constant: 8),
            lblWelcome.centerYAnchor.constraint(equalTo: headerContentView.centerYAnchor),
            lblWelcome.trailingAnchor.constraint(lessThanOrEqualTo: notifIconView.leadingAnchor, constant: -8),

            // Notification icon — RIGHT
            notifIconView.trailingAnchor.constraint(equalTo: headerContentView.trailingAnchor, constant: -15),
            notifIconView.centerYAnchor.constraint(equalTo: headerContentView.centerYAnchor),
            notifIconView.widthAnchor.constraint(equalToConstant: 30),
            notifIconView.heightAnchor.constraint(equalToConstant: 30),
            imgNotif.centerXAnchor.constraint(equalTo: notifIconView.centerXAnchor),
            imgNotif.centerYAnchor.constraint(equalTo: notifIconView.centerYAnchor),
            imgNotif.widthAnchor.constraint(equalToConstant: 22),
            imgNotif.heightAnchor.constraint(equalToConstant: 22),
            btnNotif.topAnchor.constraint(equalTo: notifIconView.topAnchor),
            btnNotif.leadingAnchor.constraint(equalTo: notifIconView.leadingAnchor),
            btnNotif.trailingAnchor.constraint(equalTo: notifIconView.trailingAnchor),
            btnNotif.bottomAnchor.constraint(equalTo: notifIconView.bottomAnchor),

            headerContentView.heightAnchor.constraint(equalToConstant: 55),
        ])
    }

    private func setupSearchBar() {
        searchBarView.backgroundColor = .clear
        searchBarView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBarView)

        // Search box
        searchBox.backgroundColor = .white
        searchBox.layer.cornerRadius = 22.5
        searchBox.layer.borderWidth = 1
        searchBox.layer.borderColor = UIColor.systemGray3.cgColor
        searchBox.translatesAutoresizingMaskIntoConstraints = false
        searchBarView.addSubview(searchBox)

        tfSearch.placeholder = "Search events"
        tfSearch.font = UIFont.systemFont(ofSize: 14)
        tfSearch.borderStyle = .none
        tfSearch.returnKeyType = .search
        tfSearch.addTarget(self, action: #selector(searchTextChanged), for: .editingChanged)
        tfSearch.delegate = self
        tfSearch.translatesAutoresizingMaskIntoConstraints = false
        searchBox.addSubview(tfSearch)

        imgSearchIcon.image = UIImage(named: "ic_search")
        imgSearchIcon.contentMode = .scaleAspectFit
        imgSearchIcon.translatesAutoresizingMaskIntoConstraints = false
        searchBox.addSubview(imgSearchIcon)

        // Filter button
        filterView.backgroundColor = .clear
        filterView.translatesAutoresizingMaskIntoConstraints = false
        searchBarView.addSubview(filterView)

        imgFilterIcon.image = UIImage(named: "ic_filter") ?? UIImage(systemName: "line.3.horizontal.decrease")
        imgFilterIcon.contentMode = .scaleAspectFit
        imgFilterIcon.tintColor = UIColor(red: 0.373, green: 0.325, blue: 0.129, alpha: 1)
        imgFilterIcon.translatesAutoresizingMaskIntoConstraints = false
        filterView.addSubview(imgFilterIcon)

        lblFilter.text = "Filter"
        lblFilter.font = UIFont.systemFont(ofSize: 12)
        lblFilter.textColor = UIColor(red: 0.373, green: 0.325, blue: 0.129, alpha: 1)
        lblFilter.translatesAutoresizingMaskIntoConstraints = false
        filterView.addSubview(lblFilter)

        btnFilterTap.translatesAutoresizingMaskIntoConstraints = false
        btnFilterTap.addTarget(self, action: #selector(tappedFilter), for: .touchUpInside)
        filterView.addSubview(btnFilterTap)

        // Layout
        NSLayoutConstraint.activate([
            imgSearchIcon.trailingAnchor.constraint(equalTo: searchBox.trailingAnchor, constant: -15),
            imgSearchIcon.centerYAnchor.constraint(equalTo: searchBox.centerYAnchor),
            imgSearchIcon.widthAnchor.constraint(equalToConstant: 25),
            imgSearchIcon.heightAnchor.constraint(equalToConstant: 25),

            tfSearch.leadingAnchor.constraint(equalTo: searchBox.leadingAnchor, constant: 15),
            tfSearch.trailingAnchor.constraint(equalTo: imgSearchIcon.leadingAnchor, constant: -8),
            tfSearch.topAnchor.constraint(equalTo: searchBox.topAnchor, constant: 5),
            tfSearch.bottomAnchor.constraint(equalTo: searchBox.bottomAnchor, constant: -5),

            imgFilterIcon.leadingAnchor.constraint(equalTo: filterView.leadingAnchor, constant: 8),
            imgFilterIcon.centerYAnchor.constraint(equalTo: filterView.centerYAnchor),
            imgFilterIcon.widthAnchor.constraint(equalToConstant: 18),
            imgFilterIcon.heightAnchor.constraint(equalToConstant: 18),

            lblFilter.leadingAnchor.constraint(equalTo: imgFilterIcon.trailingAnchor, constant: 4),
            lblFilter.centerYAnchor.constraint(equalTo: filterView.centerYAnchor),
            lblFilter.trailingAnchor.constraint(equalTo: filterView.trailingAnchor, constant: -8),

            btnFilterTap.topAnchor.constraint(equalTo: filterView.topAnchor),
            btnFilterTap.leadingAnchor.constraint(equalTo: filterView.leadingAnchor),
            btnFilterTap.trailingAnchor.constraint(equalTo: filterView.trailingAnchor),
            btnFilterTap.bottomAnchor.constraint(equalTo: filterView.bottomAnchor),

            searchBox.leadingAnchor.constraint(equalTo: searchBarView.leadingAnchor),
            searchBox.centerYAnchor.constraint(equalTo: searchBarView.centerYAnchor),
            searchBox.trailingAnchor.constraint(equalTo: filterView.leadingAnchor, constant: -5),
            searchBox.heightAnchor.constraint(equalToConstant: 45),

            filterView.trailingAnchor.constraint(equalTo: searchBarView.trailingAnchor),
            filterView.centerYAnchor.constraint(equalTo: searchBarView.centerYAnchor),
            filterView.heightAnchor.constraint(equalToConstant: 45),

            searchBarView.heightAnchor.constraint(equalToConstant: 45),
        ])
    }

    private func setupTitle() {
        lblEventsTitle.text = "Events"
        lblEventsTitle.font = UIFont.systemFont(ofSize: 17, weight: .medium)
        lblEventsTitle.textColor = UIColor(named: "primary_color") ?? .darkGray
        lblEventsTitle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(lblEventsTitle)

        let calImg = UIImage(systemName: "calendar")?.withRenderingMode(.alwaysTemplate)
        btnCalendar.setImage(calImg, for: .normal)
        btnCalendar.tintColor = UIColor(named: "primary_color") ?? .darkGray
        btnCalendar.translatesAutoresizingMaskIntoConstraints = false
        btnCalendar.addTarget(self, action: #selector(tappedCalendar), for: .touchUpInside)
        view.addSubview(btnCalendar)
    }

    private func setupTable() {
        tableView.register(
            UINib(nibName: "EventsTblViewCell", bundle: nil),
            forCellReuseIdentifier: "EventsTblViewCell"
        )
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 90, right: 0)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        lblNoEvents.text = "No events found"
        lblNoEvents.textAlignment = .center
        lblNoEvents.font = UIFont.systemFont(ofSize: 13)
        lblNoEvents.textColor = UIColor.lightGray
        lblNoEvents.isHidden = true
        lblNoEvents.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(lblNoEvents)
    }

    private func setupTabBar() {
        tabBarContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tabBarContainer)

        // Background image
        let tabBG = UIImageView(image: UIImage(named: "tabBG"))
        tabBG.contentMode = .scaleAspectFill
        tabBG.translatesAutoresizingMaskIntoConstraints = false
        tabBarContainer.addSubview(tabBG)

        // Stack view for tabs
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false
        tabBarContainer.addSubview(stack)

        // Tab items: Home | Events(active) | [blank] | Steps | Path
        let tabItems: [(icon: String, label: String, action: Selector)] = [
            ("ic_Home", "Home", #selector(clickedHomeTab)),
            ("ic_Message", "Events", #selector(clickedEventsTab)),
            ("", "", #selector(clickedEventsTab)), // placeholder for FAB
            ("ic_Steps", "Steps", #selector(clickedStepsTab)),
            ("ic_Path", "Path", #selector(clickedPathTab)),
        ]

        for (index, item) in tabItems.enumerated() {
            let container = UIView()
            container.backgroundColor = .clear
            stack.addArrangedSubview(container)

            if index == 2 { continue } // blank center slot for FAB

            let icon = UIImageView(image: UIImage(named: item.icon)?.withRenderingMode(.alwaysTemplate))
            icon.contentMode = .scaleAspectFit
            icon.tintColor = .white
            icon.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(icon)
            tabIcons.append(icon)

            let lbl = UILabel()
            lbl.text = item.label
            lbl.font = UIFont.systemFont(ofSize: 14)
            lbl.textColor = .white
            lbl.textAlignment = .center
            lbl.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(lbl)
            tabLabels.append(lbl)

            let btn = UIButton(type: .system)
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.addTarget(self, action: item.action, for: .touchUpInside)
            container.addSubview(btn)

            NSLayoutConstraint.activate([
                icon.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                icon.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
                icon.widthAnchor.constraint(equalToConstant: 25),
                icon.heightAnchor.constraint(equalToConstant: 25),
                lbl.centerXAnchor.constraint(equalTo: icon.centerXAnchor),
                lbl.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 5),
                btn.topAnchor.constraint(equalTo: container.topAnchor),
                btn.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                btn.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                btn.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            ])
        }

        // FAB center button
        let fabView = UIView()
        fabView.backgroundColor = UIColor(red: 0.447, green: 0.651, blue: 0.706, alpha: 1) // colorFab #729BB4
        fabView.layer.cornerRadius = 37.5
        fabView.translatesAutoresizingMaskIntoConstraints = false
        tabBarContainer.addSubview(fabView)

        let fabIcon = UIImageView(image: UIImage(named: "ic_plus"))
        fabIcon.contentMode = .scaleAspectFit
        fabIcon.translatesAutoresizingMaskIntoConstraints = false

        let fabBtn = UIButton(type: .system)
        fabBtn.translatesAutoresizingMaskIntoConstraints = false
        fabBtn.addTarget(self, action: #selector(tappedCreateEvent), for: .touchUpInside)

        tabBarContainer.addSubview(fabView)
        fabView.addSubview(fabIcon)
        fabView.addSubview(fabBtn)

        // Layout tab bar
        NSLayoutConstraint.activate([
            tabBG.topAnchor.constraint(equalTo: tabBarContainer.topAnchor),
            tabBG.leadingAnchor.constraint(equalTo: tabBarContainer.leadingAnchor),
            tabBG.trailingAnchor.constraint(equalTo: tabBarContainer.trailingAnchor),
            tabBG.bottomAnchor.constraint(equalTo: tabBarContainer.bottomAnchor),

            stack.leadingAnchor.constraint(equalTo: tabBarContainer.leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: tabBarContainer.trailingAnchor, constant: -10),
            stack.topAnchor.constraint(equalTo: tabBarContainer.topAnchor),
            stack.bottomAnchor.constraint(equalTo: tabBarContainer.bottomAnchor),

            tabBarContainer.heightAnchor.constraint(equalToConstant: 80),

            fabView.centerXAnchor.constraint(equalTo: tabBarContainer.centerXAnchor),
            fabView.centerYAnchor.constraint(equalTo: tabBarContainer.topAnchor),
            fabView.widthAnchor.constraint(equalToConstant: 75),
            fabView.heightAnchor.constraint(equalToConstant: 75),

            fabIcon.centerXAnchor.constraint(equalTo: fabView.centerXAnchor),
            fabIcon.centerYAnchor.constraint(equalTo: fabView.centerYAnchor),
            fabIcon.widthAnchor.constraint(equalToConstant: 20),
            fabIcon.heightAnchor.constraint(equalToConstant: 20),

            fabBtn.topAnchor.constraint(equalTo: fabView.topAnchor),
            fabBtn.leadingAnchor.constraint(equalTo: fabView.leadingAnchor),
            fabBtn.trailingAnchor.constraint(equalTo: fabView.trailingAnchor),
            fabBtn.bottomAnchor.constraint(equalTo: fabView.bottomAnchor),
        ])
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            // Header background (top safe area + 118pt)
            headerBgView.topAnchor.constraint(equalTo: view.topAnchor),
            headerBgView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerBgView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerBgView.heightAnchor.constraint(equalToConstant: 118),

            // Header content (below safe area, 55pt)
            headerContentView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerContentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerContentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            // Search bar
            searchBarView.topAnchor.constraint(equalTo: headerContentView.bottomAnchor, constant: 15),
            searchBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 15),
            searchBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -15),

            // Title
            lblEventsTitle.topAnchor.constraint(equalTo: searchBarView.bottomAnchor, constant: 15),
            lblEventsTitle.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 15),
            lblEventsTitle.trailingAnchor.constraint(lessThanOrEqualTo: btnCalendar.leadingAnchor, constant: -8),

            // Calendar icon button
            btnCalendar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -15),
            btnCalendar.centerYAnchor.constraint(equalTo: lblEventsTitle.centerYAnchor),
            btnCalendar.widthAnchor.constraint(equalToConstant: 28),
            btnCalendar.heightAnchor.constraint(equalToConstant: 28),

            // Table
            tableView.topAnchor.constraint(equalTo: lblEventsTitle.bottomAnchor, constant: 10),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            // No events label
            lblNoEvents.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            lblNoEvents.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),

            // Tab bar
            tabBarContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabBarContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabBarContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    // MARK: - Bind

    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] in
            DispatchQueue.main.async {
                self?.allEvents = self?.viewModel.events ?? []
                self?.tableView.reloadData()
                self?.lblNoEvents.isHidden = !(self?.allEvents.isEmpty ?? true)
            }
        }
        viewModel.onError = { [weak self] msg in
            DispatchQueue.main.async {
                self?.lblNoEvents.isHidden = false
                self?.lblNoEvents.text = "Failed to load events"
            }
        }
        viewModel.onBallotSuccess = { [weak self] ballot in
            DispatchQueue.main.async {
                guard let self = self else { return }
                let vc = EventVoteVC(ballot: ballot)
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
        viewModel.onBallotError = { [weak self] msg in
            DispatchQueue.main.async {
                self?.showToast(msg)
            }
        }
        viewModel.onDetailSuccess = { [weak self] detail in
            DispatchQueue.main.async {
                guard let self = self else { return }
                let vc = EventResultVC(detail: detail)
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
        viewModel.onDetailError = { [weak self] msg in
            DispatchQueue.main.async {
                self?.showToast(msg)
            }
        }
        viewModel.onDeleteSuccess = { [weak self] msg in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.allEvents = self.viewModel.events
                self.tableView.reloadData()
                self.showToast(msg.isEmpty ? "Event deleted." : msg)
            }
        }
    }

    private func showToast(_ message: String) {
        let toast = UILabel()
        toast.text = message
        toast.textAlignment = .center
        toast.font = UIFont.systemFont(ofSize: 14)
        toast.textColor = .white
        toast.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        toast.layer.cornerRadius = 10
        toast.clipsToBounds = true
        toast.numberOfLines = 0
        view.addSubview(toast)
        toast.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            toast.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            toast.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            toast.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -90),
            toast.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
        ])
        UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut) {
            toast.alpha = 0
        } completion: { _ in
            toast.removeFromSuperview()
        }
    }

    // MARK: - Actions

    @objc private func searchTextChanged() {
        searchTimer?.invalidate()
        searchTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.viewModel.fetchEvents(search: self?.tfSearch.text)
        }
    }

    @objc private func tappedFilter() {
        let alert = UIAlertController(title: "Filter Events", message: nil, preferredStyle: .actionSheet)
        let types = ["All", "Meeting", "Reminder", "Vote"]
        for type in types {
            alert.addAction(UIAlertAction(title: type, style: .default) { [weak self] _ in
                guard let self = self else { return }
                let eventType = type == "All" ? nil : type
                self.viewModel.fetchEvents(search: self.tfSearch.text, eventType: eventType)
                self.lblFilter.text = type == "All" ? "Filter" : type
            })
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = filterView
        }
        present(alert, animated: true)
    }

    @objc private func tappedCalendar() {
        let vc = CalendarEventsVC()
        navigationController?.pushViewController(vc, animated: true)
    }

    @objc private func tappedCreateEvent() {
        let vc = CreateEventVC(mode: .create(targetType: nil, targetId: nil, pathName: nil, trackName: nil, destinationName: nil))
        navigationController?.pushViewController(vc, animated: true)
    }

    @objc func tappedSideMenu() {
        showSideMenu()
    }

    // MARK: - Tab actions

    @objc func clickedHomeTab() {
        let vc = HomeVC()
        navigationController?.pushViewController(vc, animated: false)
    }

    @objc func clickedEventsTab() {
        // Already on Events
    }

    @objc func clickedStepsTab() {
        let vc = MyStepsVC()
        navigationController?.pushViewController(vc, animated: false)
    }

    @objc func clickedPathTab() {
        let vc = PathActivitiesVC()
        navigationController?.pushViewController(vc, animated: false)
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension EventsVC: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return allEvents.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "EventsTblViewCell",
            for: indexPath
        ) as! EventsTblViewCell
        let event = allEvents[indexPath.row]
        cell.configure(with: event)
        if let eventId = event.id {
            cell.onVoteClick = { [weak self] in
                self?.viewModel.fetchBallot(eventId: eventId)
            }
            cell.onResultClick = { [weak self] in
                self?.viewModel.fetchEventDetail(eventId: eventId)
            }
            cell.onDeleteClick = { [weak self] in
                guard let self = self else { return }
                let title = event.title ?? "this event"
                let alert = UIAlertController(
                    title: "Delete Event",
                    message: "Are you sure you want to delete \"\(title)\"?\nThis action cannot be undone.",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
                    self.viewModel.deleteEvent(eventId: eventId)
                })
                self.present(alert, animated: true)
            }
            cell.onMeetingLinkClick = {
                guard let link = event.meeting?.link, !link.isEmpty,
                      let url = URL(string: link) else { return }
                UIApplication.shared.open(url)
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let eventId = allEvents[indexPath.row].id else { return }
        let vc = CreateEventVC(mode: .detail(eventId: eventId))
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - UIScrollViewDelegate (pagination)
extension EventsVC: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let frameHeight = scrollView.frame.size.height
        if offsetY > contentHeight - frameHeight - 100 {
            viewModel.loadNextPage()
        }
    }
}

// MARK: - UITextFieldDelegate
extension EventsVC: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        viewModel.fetchEvents(search: textField.text)
        return true
    }
}

// MARK: - NSLayoutConstraint helper
private extension UIView {
    func centerX(in view: UIView) -> NSLayoutConstraint {
        return centerXAnchor.constraint(equalTo: view.centerXAnchor)
    }
    func centerY(in view: UIView) -> NSLayoutConstraint {
        return centerYAnchor.constraint(equalTo: view.centerYAnchor)
    }
}
