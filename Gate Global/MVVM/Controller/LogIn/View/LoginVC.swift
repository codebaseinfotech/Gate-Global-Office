//
//  LoginVC.swift
//  Gate Global
//
//  Created by iMac on 04/11/25.
//

import UIKit

class LoginVC: UIViewController {

    @IBOutlet weak var txtEmail: UITextField!
    @IBOutlet weak var txtPassword: UITextField!
    
    var viewModel = LoginVM()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        txtEmail.text = "kaushik.vnerds@gmail.com"
        txtPassword.text = "123456"

        bindViewModel()
        // Do any additional setup after loading the view.
    }
    
    func bindViewModel() {
        viewModel.successLogin = { [weak self] in
            DispatchQueue.main.async {
                let vc = OTPVerificationVC()
                vc.identifier = self?.txtEmail.text ?? ""
                self?.navigationController?.pushViewController(vc, animated: true)
            }
        }
        viewModel.failureLogin = { [weak self] message in
            DispatchQueue.main.async {
                self?.setUpMakeToast(msg: message)
            }
        }
    }
    
    @IBAction func clickedForgetPass(_ sender: Any) {
        let vc = ForgotPasswordVC()
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func clickedLogin(_ sender: Any) {
        guard let email = txtEmail.text, !email.isEmpty else {
            setUpMakeToast(msg: "Please enter your email address")
            return
        }

        guard isValidEmail(email) else {
            setUpMakeToast(msg: "Please enter a valid email address")
            return
        }

        guard let password = txtPassword.text, !password.isEmpty else {
            setUpMakeToast(msg: "Please enter your password")
            return
        }

        if password.count < 6 {
            setUpMakeToast(msg: "Password must be at least 6 characters")
            return
        }

        viewModel.callLoginAPI(email: email, password: password)
    }

    private func isValidEmail(_ email: String) -> Bool {
        let pattern = "[a-zA-Z0-9._%+\\-]+@[a-zA-Z0-9.\\-]+\\.[a-zA-Z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", pattern).evaluate(with: email)
    }
    
    @IBAction func clickedGoogle(_ sender: Any) {
        
    }
    
}
