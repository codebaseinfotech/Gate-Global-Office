//
//  CreateEventVM.swift
//  Gate Global
//

import Foundation

struct CreateEventResponse: Codable {
    let success: Bool
    let message: String
}

class CreateEventVM {

    var onSuccess: ((String) -> Void)?
    var onError: ((String) -> Void)?

    func createEvent(params: [String: Any]) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .post,
            url: .events,
            parameters: params,
            needUserToken: true,
            responseType: CreateEventResponse.self,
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
