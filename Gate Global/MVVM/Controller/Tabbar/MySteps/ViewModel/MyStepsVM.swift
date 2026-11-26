//
//  MyStepsVM.swift
//  Gate Global
//

import Foundation

class MyStepsVM {

    var steps: [StepItem] = []

    var onSuccess: (() -> Void)?
    var onError: ((String) -> Void)?
    var onStatusUpdateSuccess: ((String) -> Void)?

    func fetchSteps() {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .get,
            url: .steps,
            parameters: [:],
            needUserToken: true,
            responseType: StepsListResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, statusCode in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }

            if let error = error {
                self.onError?(error)
                return
            }

            guard let response = response else {
                self.onError?("No response")
                return
            }

            if response.success {
                self.steps = response.data?.steps ?? []
                self.onSuccess?()
            } else {
                self.onError?(response.message)
            }
        }
    }

    func updateStepStatus(stepId: Int, status: String) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .post,
            url: .steps,
            parameters: ["status": status],
            pathComponent: "/\(stepId)/status",
            needUserToken: true,
            responseType: UpdateStepStatusResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }

            if let error = error {
                self.onError?(error)
                return
            }

            guard let response = response else {
                self.onError?("No response")
                return
            }

            if response.success {
                self.onStatusUpdateSuccess?(response.message)
            } else {
                self.onError?(response.message)
            }
        }
    }
}
