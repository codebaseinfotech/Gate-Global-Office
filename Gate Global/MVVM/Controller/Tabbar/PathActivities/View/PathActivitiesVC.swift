//
//  PathActivitiesVC.swift
//  Gate Global
//
//  Created by iMac on 06/11/25.
//

import UIKit

class PathActivitiesVC: UIViewController {

    @IBOutlet weak var tblViewPaths: UITableView!
    @IBOutlet weak var lblTabHome: UILabel!
    @IBOutlet weak var lblTabEvents: UILabel!
    @IBOutlet weak var lblTabSteps: UILabel!
    @IBOutlet weak var lblTabPath: UILabel!
    @IBOutlet weak var imgTabHome: UIImageView!
    @IBOutlet weak var imgTabEvents: UIImageView!
    @IBOutlet weak var imgTabSteps: UIImageView!
    @IBOutlet weak var imgTabPath: UIImageView!
    
    let viewModel = PathActivitiesVM()
    private var pgWelcomeLbl: UILabel?
    private var pgInitialsLbl: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()

        tblViewPaths.register(UINib(nibName: "PathsTblViewCell", bundle: nil), forCellReuseIdentifier: "PathsTblViewCell")
        tblViewPaths.delegate = self
        tblViewPaths.dataSource = self
        tblViewPaths.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 100, right: 0)
        [imgTabHome, imgTabEvents, imgTabSteps, imgTabPath].forEach {
            $0?.image = $0?.image?.withRenderingMode(.alwaysTemplate)
        }

        viewModel.onSuccess = { [self] in
            DispatchQueue.main.async {
                self.tblViewPaths.reloadData()
            }
        }

        viewModel.onError = { error in
            print("Error:", error)
        }

        let (w, i) = installAndroidHeader(sideMenuAction: #selector(tappedSideMenu(_:)))
        pgWelcomeLbl = w
        pgInitialsLbl = i
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        updateAndroidHeaderUser(welcome: pgWelcomeLbl, initials: pgInitialsLbl)
        highlightActiveTab(index: 3)
        viewModel.fetchPaths()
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

    @IBAction func clickedHomeTab(_ sender: Any) {
        let vc = HomeVC()
        self.navigationController?.pushViewController(vc, animated: false)
    }
    
    @IBAction func clickedMessageTab(_ sender: Any) {
        let vc = EventsVC()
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
    
    @IBAction func tappedCreatePath(_ sender: Any) {
        let vc = CreatePathVC()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func tappedSideMenu(_ sender: Any) {
        showSideMenu()
    }
    
}

extension PathActivitiesVC: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.paths.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = self.tblViewPaths.dequeueReusableCell(withIdentifier: "PathsTblViewCell") as! PathsTblViewCell
        
        let path = viewModel.paths[indexPath.row]
        cell.configure(with: path)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
}
