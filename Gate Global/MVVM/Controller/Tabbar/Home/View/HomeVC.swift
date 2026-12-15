//
//  HomeVC.swift
//  Gate Global
//
//  Created by iMac on 04/11/25.
//

import UIKit

class HomeVC: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var lblWelcomeBack: UILabel!
    @IBOutlet weak var collectionVIewRecentSteps: UICollectionView!
    // Tab bar outlets
    @IBOutlet weak var lblTabHome: UILabel!
    @IBOutlet weak var lblTabEvents: UILabel!
    @IBOutlet weak var lblTabSteps: UILabel!
    @IBOutlet weak var lblTabPath: UILabel!
    @IBOutlet weak var imgTabHome: UIImageView!
    @IBOutlet weak var imgTabEvents: UIImageView!
    @IBOutlet weak var imgTabSteps: UIImageView!
    @IBOutlet weak var imgTabPath: UIImageView!
    @IBOutlet weak var collectionViewUpcomingEvents: UICollectionView!
    @IBOutlet weak var collectionVIewPathActivities: UICollectionView!
    @IBOutlet weak var tblViewDayStream: UITableView!
    @IBOutlet weak var dayStreamHeightConst: NSLayoutConstraint!

    // MARK: - Programmatic header labels
    private var pgWelcomeLbl: UILabel?
    private var pgInitialsLbl: UILabel?

    // MARK: - ViewModels
    private let stepsVM = MyStepsVM()
    private let eventsVM = EventsVM()
    private let pathVM = PathActivitiesVM()

    // MARK: - Data
    private var steps: [StepItem] = []
    private var events: [EventItem] = []
    private var paths: [PathModel] = []

    // MARK: - Layout helpers
    private var SlidarflowLayout: UICollectionViewFlowLayout {
        let layout = UICollectionViewFlowLayout()
        let padding: CGFloat = 15
        let availableWidth = collectionVIewRecentSteps.frame.width - padding * 2.1
        layout.itemSize = CGSize(width: availableWidth, height: 340)
        layout.sectionInset = UIEdgeInsets(top: 0, left: padding, bottom: 0, right: padding)
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 5
        layout.minimumLineSpacing = 10
        return layout
    }

    private var UpcomingflowLayout: UICollectionViewFlowLayout {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 100, height: 100)
        layout.sectionInset = UIEdgeInsets(top: 0, left: 15, bottom: 0, right: 15)
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        return layout
    }

    private var PathflowLayout: UICollectionViewFlowLayout {
        let layout = UICollectionViewFlowLayout()
        let padding: CGFloat = 15
        let availableWidth = collectionVIewPathActivities.frame.width - padding * 2.2
        layout.itemSize = CGSize(width: availableWidth, height: 455)
        layout.sectionInset = UIEdgeInsets(top: 0, left: padding, bottom: 0, right: padding)
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10
        return layout
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCollections()
        setupDayStream()
        bindViewModels()
        setupTabIcons()
        let (w, i) = installAndroidHeader(sideMenuAction: #selector(tappedSideMenu(_:)))
        pgWelcomeLbl = w
        pgInitialsLbl = i
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        updateAndroidHeaderUser(welcome: pgWelcomeLbl, initials: pgInitialsLbl)
        highlightActiveTab(index: 0)
        stepsVM.fetchSteps()
        eventsVM.fetchEvents()
        pathVM.fetchPaths()
    }

    private func setupTabIcons() {
        [imgTabHome, imgTabEvents, imgTabSteps, imgTabPath].forEach {
            $0?.image = $0?.image?.withRenderingMode(.alwaysTemplate)
        }
    }

    private func highlightActiveTab(index: Int) {
        let gold = UIColor(named: "primary_light_color") ?? UIColor(red: 0.898, green: 0.784, blue: 0.314, alpha: 1)
        let white = UIColor.white
        let labels = [lblTabHome, lblTabEvents, lblTabSteps, lblTabPath]
        let icons  = [imgTabHome, imgTabEvents, imgTabSteps, imgTabPath]
        for i in 0..<labels.count {
            let active = i == index
            labels[i]?.textColor = active ? gold : white
            icons[i]?.tintColor  = active ? gold : white
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Re-apply layouts once frame is known
        collectionVIewRecentSteps.collectionViewLayout = SlidarflowLayout
        collectionVIewPathActivities.collectionViewLayout = PathflowLayout
    }

    // MARK: - Setup

    private func setupCollections() {
        collectionVIewRecentSteps.register(
            UINib(nibName: "RecentStepsCollectionViewCell", bundle: nil),
            forCellWithReuseIdentifier: "RecentStepsCollectionViewCell")
        collectionVIewRecentSteps.delegate = self
        collectionVIewRecentSteps.dataSource = self
        collectionVIewRecentSteps.collectionViewLayout = UpcomingflowLayout // temp until layout

        collectionViewUpcomingEvents.register(
            UINib(nibName: "UpcomingEventsCollectionViewCell", bundle: nil),
            forCellWithReuseIdentifier: "UpcomingEventsCollectionViewCell")
        collectionViewUpcomingEvents.delegate = self
        collectionViewUpcomingEvents.dataSource = self
        collectionViewUpcomingEvents.collectionViewLayout = UpcomingflowLayout

        collectionVIewPathActivities.register(
            UINib(nibName: "PathActivitiesCollectionViewCell", bundle: nil),
            forCellWithReuseIdentifier: "PathActivitiesCollectionViewCell")
        collectionVIewPathActivities.delegate = self
        collectionVIewPathActivities.dataSource = self
        collectionVIewPathActivities.collectionViewLayout = UpcomingflowLayout // temp until layout
    }

    private func setupDayStream() {
        tblViewDayStream.register(
            UINib(nibName: "DayStreamTableViewCell", bundle: nil),
            forCellReuseIdentifier: "DayStreamTableViewCell")
        tblViewDayStream.delegate = self
        tblViewDayStream.dataSource = self
        tblViewDayStream.addObserver(self, forKeyPath: "contentSize", options: .new, context: nil)
    }

    private func bindViewModels() {
        stepsVM.onSuccess = { [weak self] in
            DispatchQueue.main.async {
                self?.steps = self?.stepsVM.steps ?? []
                self?.collectionVIewRecentSteps.reloadData()
            }
        }
        eventsVM.onSuccess = { [weak self] in
            DispatchQueue.main.async {
                self?.events = self?.eventsVM.events ?? []
                self?.collectionViewUpcomingEvents.reloadData()
            }
        }
        pathVM.onSuccess = { [weak self] in
            DispatchQueue.main.async {
                self?.paths = self?.pathVM.paths ?? []
                self?.collectionVIewPathActivities.reloadData()
            }
        }
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == "contentSize", let newSize = change?[.newKey] as? CGSize {
            dayStreamHeightConst.constant = newSize.height
        }
    }

    deinit {
        tblViewDayStream?.removeObserver(self, forKeyPath: "contentSize")
    }

    // MARK: - Tab actions

    @IBAction func clickedStepsTab(_ sender: Any) {
        navigationController?.setViewControllers([MyStepsVC()], animated: false)
    }

    @IBAction func clickedPathTab(_ sender: Any) {
        navigationController?.setViewControllers([PathActivitiesVC()], animated: false)
    }

    @IBAction func clickedMessageTab(_ sender: Any) {
        navigationController?.setViewControllers([EventsVC()], animated: false)
    }

    @IBAction func tappedSideMenu(_ sender: Any) {
        showSideMenu()
    }
}

// MARK: - UICollectionViewDelegate, UICollectionViewDataSource

extension HomeVC: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == collectionVIewRecentSteps { return steps.count }
        if collectionView == collectionViewUpcomingEvents { return events.count }
        if collectionView == collectionVIewPathActivities { return paths.count }
        return 0
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView == collectionVIewRecentSteps {
            let cell = collectionVIewRecentSteps.dequeueReusableCell(
                withReuseIdentifier: "RecentStepsCollectionViewCell", for: indexPath) as! RecentStepsCollectionViewCell
            cell.configure(with: steps[indexPath.row])
            return cell
        }
        if collectionView == collectionViewUpcomingEvents {
            let cell = collectionViewUpcomingEvents.dequeueReusableCell(
                withReuseIdentifier: "UpcomingEventsCollectionViewCell", for: indexPath) as! UpcomingEventsCollectionViewCell
            cell.configure(with: events[indexPath.row])
            return cell
        }
        if collectionView == collectionVIewPathActivities {
            let cell = collectionVIewPathActivities.dequeueReusableCell(
                withReuseIdentifier: "PathActivitiesCollectionViewCell", for: indexPath) as! PathActivitiesCollectionViewCell
            cell.configure(with: paths[indexPath.row])
            return cell
        }
        return UICollectionViewCell()
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == collectionVIewRecentSteps {
            let vc = UpdateStepVC(mode: .update(step: steps[indexPath.row]))
            navigationController?.pushViewController(vc, animated: true)
        } else if collectionView == collectionVIewPathActivities {
            navigationController?.pushViewController(PathActivitiesVC(), animated: true)
        } else if collectionView == collectionViewUpcomingEvents {
            guard let eventId = events[indexPath.row].id else { return }
            let vc = CreateEventVC(mode: .detail(eventId: eventId))
            navigationController?.pushViewController(vc, animated: true)
        }
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource

extension HomeVC: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 5  // Day Stream — static UI placeholder (no server endpoint yet)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tblViewDayStream.dequeueReusableCell(withIdentifier: "DayStreamTableViewCell") as! DayStreamTableViewCell
        let isFirst = indexPath.row == 0
        let isLast  = indexPath.row == tableView.numberOfRows(inSection: indexPath.section) - 1
        cell.viewBottomLine.isHidden = isLast
        if isFirst && isLast {
            cell.viewMain.layer.cornerRadius = 10
            cell.viewMain.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner,
                                                  .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else if isFirst {
            cell.viewMain.layer.cornerRadius = 10
            cell.viewMain.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        } else if isLast {
            cell.viewMain.layer.cornerRadius = 10
            cell.viewMain.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else {
            cell.viewMain.layer.cornerRadius = 0
        }
        cell.viewMain.layer.masksToBounds = true
        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
}
