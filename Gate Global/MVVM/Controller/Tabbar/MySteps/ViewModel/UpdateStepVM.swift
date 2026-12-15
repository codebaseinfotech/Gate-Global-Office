//
//  UpdateStepVM.swift
//  Gate Global
//

import Foundation

class UpdateStepVM {

    var onSuccess: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onDeleteSuccess: (() -> Void)?

    func createStep(params: [String: String], files: [MultipartFile]) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.uploadMultipart(
            urlString: .steps,
            method: "POST",
            needUserToken: true,
            parameters: params,
            files: files
        ) { [weak self] result in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            switch result {
            case .success(let data):
                if let response = try? JSONDecoder().decode(UpdateStepResponse.self, from: data) {
                    if response.success { self.onSuccess?(response.message) }
                    else { self.onError?(response.message) }
                } else {
                    self.onError?("Failed to parse response")
                }
            case .failure(let error):
                self.onError?(error.localizedDescription)
            }
        }
    }

    func updateStep(stepId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicator()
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

    func updateSubStep(subStepId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .put,
            url: .substeps,
            parameters: params,
            pathComponent: "/\(subStepId)",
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
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .delete,
            url: .substeps,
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

    func deleteStep(stepId: Int) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .delete,
            url: .steps,
            parameters: [:],
            pathComponent: "/\(stepId)",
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
        APIClient.sharedInstance.showIndicator()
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
