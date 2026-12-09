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
    var onColorTags: (([ColorTag]) -> Void)?
    var onLookups: ((LookupData) -> Void)?
    var onEventDetail: ((EventDetailFull) -> Void)?
    var onDeleted: (() -> Void)?

    // MARK: - Create Event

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

    // MARK: - Update Event

    func updateEvent(eventId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .put,
            url: .events,
            parameters: params,
            pathComponent: "/\(eventId)",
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

    // MARK: - Delete Event

    func deleteEvent(eventId: Int) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .delete,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)",
            needUserToken: true,
            responseType: CreateEventResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onDeleted?() }
            else { self.onError?(response.message) }
        }
    }

    // MARK: - Fetch Event Detail (edit / view mode)

    func fetchEventDetail(eventId: Int) {
        APIClient.sharedInstance.showIndicaor()
        APIClient.sharedInstance.request(
            method: .get,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)",
            needUserToken: true,
            responseType: EventDetailFullResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success, let detail = response.data { self.onEventDetail?(detail) }
            else { self.onError?(response.message) }
        }
    }

    // MARK: - Fetch Color Tags

    func fetchColorTags() {
        APIClient.sharedInstance.request(
            method: .get,
            url: .colorTags,
            parameters: [:],
            needUserToken: true,
            responseType: ColorTagsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, _, _ in
            guard let self = self else { return }
            if let response = response, response.success {
                self.onColorTags?(response.data ?? [])
            }
        }
    }

    // MARK: - Fetch Lookups (Repeat / Alert options)

    func fetchLookups() {
        APIClient.sharedInstance.request(
            method: .get,
            url: .getLookups,
            parameters: [:],
            needUserToken: true,
            responseType: LookupsResponseModel.self,
            parameterEncoding: .url
        ) { [weak self] response, _, _ in
            guard let self = self else { return }
            if let data = response?.data { self.onLookups?(data) }
        }
    }

    // MARK: - Upload Attachment (multipart)

    func uploadAttachment(eventId: Int, file: MultipartFile,
                          completion: @escaping (Bool, String?) -> Void) {
        APIClient.sharedInstance.uploadMultipart(
            urlString: .attachments,
            needUserToken: true,
            parameters: ["attachable_type": "event", "attachable_id": "\(eventId)"],
            files: [file]
        ) { result in
            switch result {
            case .success: completion(true, nil)
            case .failure(let err): completion(false, err.localizedDescription)
            }
        }
    }

    // MARK: - Delete Attachment

    func deleteAttachment(attachmentId: Int, completion: @escaping (Bool) -> Void) {
        APIClient.sharedInstance.request(
            method: .delete,
            url: .attachments,
            parameters: [:],
            pathComponent: "/\(attachmentId)",
            needUserToken: true,
            responseType: CreateEventResponse.self,
            parameterEncoding: .json
        ) { response, _, _ in
            completion(response?.success == true)
        }
    }
}
