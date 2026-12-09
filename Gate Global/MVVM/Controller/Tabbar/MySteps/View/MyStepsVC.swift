//
//  MyStepsVC.swift
//  Gate Global
//

import UIKit

class MyStepsVC: UIViewController {

    @IBOutlet weak var tblViewMySteps: UITableView!
    @IBOutlet weak var lblTabHome: UILabel!
    @IBOutlet weak var lblTabEvents: UILabel!
    @IBOutlet weak var lblTabSteps: UILabel!
    @IBOutlet weak var lblTabPath: UILabel!
    @IBOutlet weak var imgTabHome: UIImageView!
    @IBOutlet weak var imgTabEvents: UIImageView!
    @IBOutlet weak var imgTabSteps: UIImageView!
    @IBOutlet weak var imgTabPath: UIImageView!

    private let viewModel = MyStepsVM()
    private var steps: [StepItem] = []
    private var pgWelcomeLbl: UILabel?
    private var pgInitialsLbl: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        bindViewModel()
        [imgTabHome, imgTabEvents, imgTabSteps, imgTabPath].forEach {
            $0?.image = $0?.image?.withRenderingMode(.alwaysTemplate)
        }
        let (w, i) = installAndroidHeader(sideMenuAction: #selector(clickedSideMenu(_:)))
        pgWelcomeLbl = w
        pgInitialsLbl = i
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        updateAndroidHeaderUser(welcome: pgWelcomeLbl, initials: pgInitialsLbl)
        highlightActiveTab(index: 2)
        viewModel.fetchSteps()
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

    private func setupTableView() {
        tblViewMySteps.register(
            UINib(nibName: "MyStepsTblViewCell", bundle: nil),
            forCellReuseIdentifier: "MyStepsTblViewCell"
        )
        tblViewMySteps.delegate = self
        tblViewMySteps.dataSource = self
        tblViewMySteps.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 100, right: 0)
        tblViewMySteps.separatorStyle = .none
    }

    private func bindViewModel() {
        viewModel.onSuccess = { [weak self] in
            DispatchQueue.main.async {
                self?.steps = self?.viewModel.steps ?? []
                self?.tblViewMySteps.reloadData()
            }
        }

        viewModel.onError = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message)
            }
        }

        viewModel.onStatusUpdateSuccess = { [weak self] message in
            DispatchQueue.main.async {
                self?.showToast(message.isEmpty ? "Step status updated successfully." : message)
                self?.viewModel.fetchSteps()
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
        toast.layer.cornerRadius = 20
        toast.clipsToBounds = true
        toast.numberOfLines = 0

        view.addSubview(toast)
        toast.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            toast.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            toast.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            toast.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -90),
            toast.heightAnchor.constraint(greaterThanOrEqualToConstant: 40)
        ])

        UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut, animations: {
            toast.alpha = 0
        }, completion: { _ in
            toast.removeFromSuperview()
        })
    }

    // MARK: - Tab actions
    @IBAction func clickedHomeTab(_ sender: Any) {
        let vc = HomeVC()
        self.navigationController?.pushViewController(vc, animated: false)
    }

    @IBAction func clickedStepsTab(_ sender: Any) {
        let vc = MyStepsVC()
        self.navigationController?.pushViewController(vc, animated: false)
    }

    @IBAction func clickedPathTab(_ sender: Any) {
        let vc = PathActivitiesVC()
        self.navigationController?.pushViewController(vc, animated: false)
    }

    @IBAction func clickedMessageTab(_ sender: Any) {
        let vc = EventsVC()
        self.navigationController?.pushViewController(vc, animated: false)
    }

    @IBAction func clickedSideMenu(_ sender: Any) {
        showSideMenu()
    }
}

// MARK: - UITableViewDelegate, UITableViewDataSource
extension MyStepsVC: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return steps.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "MyStepsTblViewCell",
            for: indexPath
        ) as! MyStepsTblViewCell

        let step = steps[indexPath.row]
        cell.configure(with: step)

        cell.onStatusSelected = { [weak self] apiValue in
            guard let self = self, let stepId = self.steps[indexPath.row].id else { return }
            self.steps[indexPath.row] = self.steps[indexPath.row].withStatus(apiValue)
            self.viewModel.updateStepStatus(stepId: stepId, status: apiValue)
        }

        return cell
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let step = steps[indexPath.row]
        let vc = UpdateStepVC(mode: .update(step: step))
        navigationController?.pushViewController(vc, animated: true)
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if indexPath.row == steps.count - 2 && viewModel.canLoadMore {
            viewModel.loadNextPage()
        }
    }
}
