//
//  UpdateStepVM.swift
//  Gate Global
//

import Foundation

class UpdateStepVM {

    var onSuccess: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onDeleteSuccess: (() -> Void)?

    func updateStep(stepId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .put,
            url: .steps,
            parameters: params,
            pathComponent: "/\(stepId)",
            needUserToken: true,
            responseType: UpdateStepResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onSuccess?(response.message) }
            else { self.onError?(response.message) }
        }
    }

    func deleteSubStep(subStepId: Int) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .delete,
            url: .steps,
            parameters: [:],
            pathComponent: "/\(subStepId)",
            needUserToken: true,
            responseType: UpdateStepResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onDeleteSuccess?() }
            else { self.onError?(response.message) }
        }
    }

    func createSubStep(parentId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .post,
            url: .steps,
            parameters: params,
            pathComponent: "/\(parentId)/substeps",
            needUserToken: true,
            responseType: UpdateStepResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onSuccess?(response.message) }
            else { self.onError?(response.message) }
        }
    }
}
