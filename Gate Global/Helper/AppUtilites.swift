//
//  AppUtilites.swift
//  QR Scanner & Reader Pro
//
//  Created by Ankit Gabani on 18/06/24.
//

import UIKit
import Foundation

class AppUtilites: NSObject {
    
    class var sharedInstance: AppUtilites {
        struct Static {
            static let instance: AppUtilites = AppUtilites()
        }
        return Static.instance
    }
    
    class var deviceHasTopNotch: Bool {
        if #available(iOS 11.0,  *) {
            return UIApplication.shared.delegate?.window??.safeAreaInsets.top ?? 0 > 20
        }
        return false
    }
    
    let mainStoryboard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
    func getViewController(controllerName: String) -> UIViewController {
        return mainStoryboard.instantiateViewController(withIdentifier: controllerName)
    }
    
    class func isValidEmail(testStr:String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        
        let emailTest = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailTest.evaluate(with: testStr)
    }
    
    class func isValidPhone(value: String) -> Bool {
        let PHONE_REGEX = "^((\\+)|(00))[0-9]{6,14}$"
        let phoneTest = NSPredicate(format: "SELF MATCHES %@", PHONE_REGEX)
        let result =  phoneTest.evaluate(with: value)
        return result
    }
    
    class func validateMobile(value: String) -> Bool {
        let PHONE_REGEX = "^\\d{3}-\\d{3}-\\d{4}$"
        let phoneTest = NSPredicate(format: "SELF MATCHES %@", PHONE_REGEX)
        let result = phoneTest.evaluate(with: value)
        return result
    }

   class func isValidPassword(value: String) -> Bool {
        // least one uppercase,
        // least one digit
        // least one lowercase
        // least one symbol
        //  min 8 characters total

        value.trimmingCharacters(in: CharacterSet.whitespaces)
        let passwordRegx = "^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[#?!@$%^&<>*~:`-]).{8,}$"
        let passwordCheck = NSPredicate(format: "SELF MATCHES %@",passwordRegx)
        return passwordCheck.evaluate(with: value)
    }
    
    class func isPasswordValid(_ Password : String) -> Bool{
        let Password = NSPredicate(format: "SELF MATCHES %@", "^(?=.*[A-Z](?=.*[0-9].{>6}$")
        return Password.evaluate(with: Password)
    }

    
    // MARK: - AlertView
    
    class func showAlert(title: String, message: String, cancelButtonTitle: String) {
        
        guard let window = UIApplication.shared.keyWindow else {
            return
        }
        let alertView = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertView.addAction(UIAlertAction(title: cancelButtonTitle, style: .default))
        window.visibleViewController?.present(alertView, animated: true)
        
    }
    
    class func showAlert(title: String, message: String, actionButtonTitle: String, completionHandler : @escaping () -> Void) {
        
        guard let window = UIApplication.shared.keyWindow else {
            return
        }
        
        let alertView = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        alertView.addAction(UIAlertAction(title: actionButtonTitle, style: .default, handler: { (_) in
            completionHandler()
        }))
        
        window.visibleViewController?.present(alertView, animated: true)
        
    }
    
    class func showAlert(title: String, message: String, actionButtonTitle: String, cancelButtonTitle: String, completionHandler : @escaping () -> Void) {
        
        guard let window = UIApplication.shared.keyWindow else {
            return
        }
        
        let alertView = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        alertView.addAction(UIAlertAction(title: actionButtonTitle, style: .default, handler: { (_) in
            completionHandler()
        }))
        
        alertView.addAction(UIAlertAction(title: cancelButtonTitle, style: .default, handler: nil))
        
        window.visibleViewController?.present(alertView, animated: true)
        
    }
    
}

public extension UIWindow {
    var visibleViewController: UIViewController? {
        return UIWindow.getVisibleViewControllerFrom(self.rootViewController)
    }
    
    static func getVisibleViewControllerFrom(_ vc: UIViewController?) -> UIViewController? {
        if let nc = vc as? UINavigationController {
            return UIWindow.getVisibleViewControllerFrom(nc.visibleViewController)
        } else if let tc = vc as? UITabBarController {
            return UIWindow.getVisibleViewControllerFrom(tc.selectedViewController)
        } else {
            if let pvc = vc?.presentedViewController {
                return UIWindow.getVisibleViewControllerFrom(pvc)
            } else {
                return vc
            }
        }
    }
}

extension UIDevice {
    var hasNotch: Bool
    {
        if #available(iOS 11.0, tvOS 11.0, *) {
            let bottom = UIApplication.shared.windows.first?.safeAreaInsets.bottom ?? 0
            return bottom > 0
        } else {
            return false
        }
    }
    
    /*
     if UIDevice.current.hasNotch
     {
         //... consider notch
     }
     else
     {
        //... don't have to consider notch
     }
     */
}


extension String {
    func localizeString(string: String) -> String {
        let path = Bundle.main.path(forResource: string, ofType: "lproj")
        let bundle = Bundle(path: path!)
        return NSLocalizedString(self, tableName: nil, bundle: bundle!, value: "", comment: "")
    }
}

class Language : NSObject {
    static let shared:Language = Language()
    let APPLE_LANGUAGE_KEY = "AppleLanguages"
    
    var currentAppLang:String {
        return self.isArabic ? "ar" : "en"
    }
    var isArabic:Bool {
        set {
            UserDefaults.standard.set(newValue, forKey: "isLangugeSet")
        }
        get {
            return UserDefaults.standard.bool(forKey: "isLangugeSet")
        }
    }
    
    override init() {
        super.init()
    }
}

// MARK: - Android-style header for all tab screens
extension UIViewController {

    /// Installs [☰] [KS circle + "Welcome back name!"] [🔔] header programmatically
    /// over the existing XIB header. Returns labels so caller can populate user info.
    @discardableResult
    func installAndroidHeader(sideMenuAction: Selector) -> (welcome: UILabel, initials: UILabel) {
        let teal = UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0)
        let grey = UIColor(red: 0.831, green: 0.831, blue: 0.831, alpha: 1)

        let bgView = UIView()
        bgView.backgroundColor = grey
        bgView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bgView)

        let contentView = UIView()
        contentView.backgroundColor = grey
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentView)

        let menuBtn = UIButton(type: .system)
        let menuImg = UIImageView(image: UIImage(named: "ic_menubar"))
        menuImg.contentMode = .scaleAspectFit
        menuImg.isUserInteractionEnabled = false
        menuImg.translatesAutoresizingMaskIntoConstraints = false
        menuBtn.addSubview(menuImg)
        menuBtn.addTarget(self, action: sideMenuAction, for: .touchUpInside)
        menuBtn.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(menuBtn)

        let circleView = UIView()
        circleView.backgroundColor = teal
        circleView.layer.cornerRadius = 18
        circleView.layer.masksToBounds = true
        circleView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(circleView)

        let initialsLbl = UILabel()
        initialsLbl.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        initialsLbl.textColor = .white
        initialsLbl.textAlignment = .center
        initialsLbl.translatesAutoresizingMaskIntoConstraints = false
        circleView.addSubview(initialsLbl)

        let welcomeLbl = UILabel()
        welcomeLbl.text = "Welcome back!"
        welcomeLbl.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        welcomeLbl.textColor = UIColor(named: "primary_color") ?? .darkGray
        welcomeLbl.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(welcomeLbl)

        let bellBtn = UIButton(type: .system)
        let bellImg = UIImageView(image: UIImage(named: "ic_notification"))
        bellImg.contentMode = .scaleAspectFit
        bellImg.isUserInteractionEnabled = false
        bellImg.translatesAutoresizingMaskIntoConstraints = false
        bellBtn.addSubview(bellImg)
        bellBtn.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bellBtn)

        NSLayoutConstraint.activate([
            bgView.topAnchor.constraint(equalTo: view.topAnchor),
            bgView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bgView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bgView.heightAnchor.constraint(equalToConstant: 118),

            contentView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentView.heightAnchor.constraint(equalToConstant: 55),

            menuBtn.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            menuBtn.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            menuBtn.widthAnchor.constraint(equalToConstant: 30),
            menuBtn.heightAnchor.constraint(equalToConstant: 30),
            menuImg.centerXAnchor.constraint(equalTo: menuBtn.centerXAnchor),
            menuImg.centerYAnchor.constraint(equalTo: menuBtn.centerYAnchor),
            menuImg.widthAnchor.constraint(equalToConstant: 22),
            menuImg.heightAnchor.constraint(equalToConstant: 22),

            circleView.leadingAnchor.constraint(equalTo: menuBtn.trailingAnchor, constant: 10),
            circleView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            circleView.widthAnchor.constraint(equalToConstant: 36),
            circleView.heightAnchor.constraint(equalToConstant: 36),
            initialsLbl.centerXAnchor.constraint(equalTo: circleView.centerXAnchor),
            initialsLbl.centerYAnchor.constraint(equalTo: circleView.centerYAnchor),

            welcomeLbl.leadingAnchor.constraint(equalTo: circleView.trailingAnchor, constant: 8),
            welcomeLbl.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            welcomeLbl.trailingAnchor.constraint(lessThanOrEqualTo: bellBtn.leadingAnchor, constant: -8),

            bellBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
            bellBtn.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            bellBtn.widthAnchor.constraint(equalToConstant: 30),
            bellBtn.heightAnchor.constraint(equalToConstant: 30),
            bellImg.centerXAnchor.constraint(equalTo: bellBtn.centerXAnchor),
            bellImg.centerYAnchor.constraint(equalTo: bellBtn.centerYAnchor),
            bellImg.widthAnchor.constraint(equalToConstant: 22),
            bellImg.heightAnchor.constraint(equalToConstant: 22),
        ])

        return (welcome: welcomeLbl, initials: initialsLbl)
    }

    func updateAndroidHeaderUser(welcome: UILabel?, initials: UILabel?) {
        guard let user = GGUtilites.getCurrentUser() else { return }
        let name = user.firstName ?? ""
        welcome?.text = name.isEmpty ? "Welcome back!" : "Welcome back \(name)!"
        let ini = [user.firstName, user.lastName]
            .compactMap { $0?.first.map { String($0).uppercased() } }
            .joined()
        initials?.text = ini.isEmpty ? "?" : ini
    }
}

func setSemantricFlow() {
    if Language.shared.isArabic {
        UIView.appearance().semanticContentAttribute = .forceRightToLeft
        UICollectionView.appearance().semanticContentAttribute = .forceRightToLeft
        UITableView.appearance().semanticContentAttribute = .forceRightToLeft
        UITabBar.appearance().semanticContentAttribute = .forceRightToLeft
        UIVisualEffectView.appearance().semanticContentAttribute = .forceRightToLeft
    } else {
        UIView.appearance().semanticContentAttribute = .forceLeftToRight
        UICollectionView.appearance().semanticContentAttribute = .forceLeftToRight
        UITableView.appearance().semanticContentAttribute = .forceLeftToRight
        UIVisualEffectView.appearance().semanticContentAttribute = .forceLeftToRight
        UITabBar.appearance().semanticContentAttribute = .forceLeftToRight
    }
}
