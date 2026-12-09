//
//  AttachmentViewerVC.swift
//  Gate Global
//
//  Matches Android AttachmentViewerActivity — loads a file URL in a WKWebView.
//

import UIKit
import WebKit

class AttachmentViewerVC: UIViewController {

    // MARK: - Data
    private let fileURL: String
    private let fileName: String

    // MARK: - Colors
    private var tealColor: UIColor { UIColor(red: 0.325, green: 0.451, blue: 0.529, alpha: 1.0) }

    // MARK: - UI
    private let headerView = UIView()
    private let btnBack = UIButton(type: .system)
    private let lblTitle = UILabel()
    private let webView = WKWebView()
    private let progressBar = UIProgressView(progressViewStyle: .bar)
    private let lblError = UILabel()
    private var progressObserver: NSKeyValueObservation?

    // MARK: - Init
    init(fileURL: String, fileName: String) {
        self.fileURL = fileURL
        self.fileName = fileName
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupHeader()
        setupWebView()
        setupConstraints()
        loadAttachment()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    deinit {
        progressObserver?.invalidate()
    }

    // MARK: - Setup

    private func setupHeader() {
        headerView.backgroundColor = tealColor
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)

        btnBack.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        btnBack.tintColor = .white
        btnBack.addTarget(self, action: #selector(tappedBack), for: .touchUpInside)
        btnBack.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(btnBack)

        lblTitle.text = fileName.isEmpty ? "Attachment" : fileName
        lblTitle.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        lblTitle.textColor = .white
        lblTitle.textAlignment = .center
        lblTitle.numberOfLines = 1
        lblTitle.lineBreakMode = .byTruncatingMiddle
        lblTitle.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(lblTitle)

        NSLayoutConstraint.activate([
            btnBack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 15),
            btnBack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            btnBack.widthAnchor.constraint(equalToConstant: 36),
            btnBack.heightAnchor.constraint(equalToConstant: 36),

            lblTitle.leadingAnchor.constraint(equalTo: btnBack.trailingAnchor, constant: 8),
            lblTitle.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -55),
            lblTitle.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
        ])
    }

    private func setupWebView() {
        // Progress bar
        progressBar.trackTintColor = tealColor.withAlphaComponent(0.2)
        progressBar.progressTintColor = tealColor
        progressBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(progressBar)

        // WebView
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        progressObserver = webView.observe(\.estimatedProgress, options: .new) { [weak self] _, change in
            DispatchQueue.main.async {
                guard let self = self else { return }
                let progress = Float(change.newValue ?? 0)
                self.progressBar.setProgress(progress, animated: true)
                self.progressBar.isHidden = progress >= 1.0
            }
        }

        // Error label
        lblError.text = "Unable to load this attachment."
        lblError.textAlignment = .center
        lblError.font = UIFont.systemFont(ofSize: 14)
        lblError.textColor = .gray
        lblError.numberOfLines = 0
        lblError.isHidden = true
        lblError.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(lblError)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 55),

            progressBar.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            progressBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progressBar.heightAnchor.constraint(equalToConstant: 3),

            webView.topAnchor.constraint(equalTo: progressBar.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            lblError.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            lblError.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            lblError.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 30),
            lblError.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -30),
        ])
    }

    private func loadAttachment() {
        guard let url = URL(string: fileURL) else {
            lblError.isHidden = false
            return
        }

        // For PDFs and common documents, use Google Docs viewer as fallback
        let lower = fileURL.lowercased()
        let isDirectlyRenderable = lower.hasSuffix(".pdf") || lower.hasSuffix(".png")
            || lower.hasSuffix(".jpg") || lower.hasSuffix(".jpeg") || lower.hasSuffix(".gif")
            || lower.hasSuffix(".webp") || lower.hasSuffix(".html")

        if isDirectlyRenderable {
            webView.load(URLRequest(url: url))
        } else {
            // Use Google Docs viewer for Office documents, etc.
            let encoded = fileURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? fileURL
            let viewerURLString = "https://docs.google.com/viewer?url=\(encoded)&embedded=true"
            if let viewerURL = URL(string: viewerURLString) {
                webView.load(URLRequest(url: viewerURL))
            } else {
                webView.load(URLRequest(url: url))
            }
        }
    }

    // MARK: - Actions

    @objc private func tappedBack() {
        navigationController?.popViewController(animated: true)
    }
}

// MARK: - WKNavigationDelegate
extension AttachmentViewerVC: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        progressBar.isHidden = true
        lblError.isHidden = false
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        progressBar.isHidden = true
        lblError.isHidden = false
    }
}
