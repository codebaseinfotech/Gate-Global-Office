//
//  SplashVC.swift
//  Gate Global
//

import UIKit

class SplashVC: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupLogo()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            AppDelegate.appDelegate.navigateFromSplash()
        }
    }

    private func setupLogo() {
        let logo = UIImageView(image: UIImage(named: "appLogo"))
        logo.contentMode = .scaleAspectFit
        logo.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(logo)
        NSLayoutConstraint.activate([
            logo.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logo.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            logo.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.5),
            logo.heightAnchor.constraint(equalTo: logo.widthAnchor)
        ])
    }
}

