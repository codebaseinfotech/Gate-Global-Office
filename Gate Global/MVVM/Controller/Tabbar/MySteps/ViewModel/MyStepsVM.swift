//
//  MyStepsVM.swift
//  Gate Global
//

import Foundation

class MyStepsVM {

    private(set) var steps: [StepItem] = []

    var onSuccess: (() -> Void)?
    var onError: ((String) -> Void)?
    var onStatusUpdateSuccess: ((String) -> Void)?

    // Pagination state
    private var currentPage = 0
    private var lastPage = 1
    private var isLoading = false
    private var currentSearch: String?
    private var currentStatus: String?

    var canLoadMore: Bool { !isLoading && currentPage < lastPage }

    // MARK: - Fetch (resets to page 1)

    func fetchSteps(search: String? = nil, status: String? = nil) {
        currentSearch = search
        currentStatus = status
        currentPage = 0
        lastPage = 1
        steps = []
        loadPage(1)
    }

    // MARK: - Load next page

    func loadNextPage() {
        guard canLoadMore else { return }
        loadPage(currentPage + 1)
    }

    private func loadPage(_ page: Int) {
        guard !isLoading else { return }
        isLoading = true
        var params: [String: Any] = ["page": page]
        if let search = currentSearch, !search.isEmpty { params["search"] = search }
        if let status = currentStatus, !status.isEmpty { params["status"] = status }

        if page == 1 { APIClient.sharedInstance.showIndicator() }
        APIClient.sharedInstance.request(
            method: .get,
            url: .steps,
            parameters: params,
            needUserToken: true,
            responseType: StepsListResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            if page == 1 { APIClient.sharedInstance.hideIndicator() }
            guard let self = self else { return }
            self.isLoading = false
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success {
                let newItems = response.data?.steps ?? []
                self.currentPage = response.data?.pagination?.currentPage ?? page
                self.lastPage = response.data?.pagination?.lastPage ?? page
                self.steps.append(contentsOf: newItems)
                self.onSuccess?()
            } else {
                self.onError?(response.message)
            }
        }
    }

    // MARK: - Update Status

    func updateStepStatus(stepId: Int, status: String) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .post,
            url: .steps,
            parameters: ["status": status],
            pathComponent: "/\(stepId)/status",
            needUserToken: true,
            responseType: UpdateStepStatusResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onStatusUpdateSuccess?(response.message) }
            else { self.onError?(response.message) }
        }
    }
}
