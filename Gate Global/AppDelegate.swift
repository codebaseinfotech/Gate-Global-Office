//
//  AppDelegate.swift
//  Gate Global
//
//  Created by iMac on 03/11/25.
//

import UIKit
import IQKeyboardManagerSwift

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?
    
    static var appDelegate: AppDelegate {
        get {
            return UIApplication.shared.delegate as! AppDelegate
        }
    }

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        IQKeyboardManager.shared.enable = true
        setUpSplash()
        return true
    }

    func setUpSplash() {
        let splash = SplashVC()
        let nav = UINavigationController(rootViewController: splash)
        nav.navigationBar.isHidden = true
        self.window?.rootViewController = nav
        self.window?.makeKeyAndVisible()
    }

    func navigateFromSplash() {
        if GGUtilites.getIsCurrentUser() {
            setUpHome()
        } else {
            setUpLogin()
        }
    }

    func setUpLogin() {
        let login = LoginVC()
        let nav = UINavigationController(rootViewController: login)
        nav.navigationBar.isHidden = true
        self.window?.rootViewController = nav
        self.window?.makeKeyAndVisible()
    }

    func setUpHome() {
        let home = HomeVC()
        let nav = UINavigationController(rootViewController: home)
        nav.navigationBar.isHidden = true
        self.window?.rootViewController = nav
        self.window?.makeKeyAndVisible()
    }

}

