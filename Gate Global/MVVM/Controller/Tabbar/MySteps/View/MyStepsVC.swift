//
//  MyStepsVC.swift
//  Gate Global
//

import UIKit

class MyStepsVC: UIViewController {

    @IBOutlet weak var tblViewMySteps: UITableView!

    private let viewModel = MyStepsVM()
    private var steps: [StepItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.fetchSteps()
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

    @IBAction func clickedMessageTab(_ sender: Any) {}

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
            let step = self.steps[indexPath.row]
            self.steps[indexPath.row] = StepItem(
                id: step.id,
                name: step.name,
                description: step.description,
                status: apiValue,
                dueAt: step.dueAt,
                hashtag: step.hashtag,
                parentId: step.parentId,
                assignedUsers: step.assignedUsers,
                attachments: step.attachments,
                steppable: step.steppable,
                substeps: step.substeps,
                repeatFrequency: step.repeatFrequency,
                alert1Minutes: step.alert1Minutes,
                alert2Minutes: step.alert2Minutes,
                autoCalendarReminder: step.autoCalendarReminder
            )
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
}
