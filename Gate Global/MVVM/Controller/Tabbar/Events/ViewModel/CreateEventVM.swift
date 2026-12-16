//
//  CreateEventVM.swift
//  Gate Global
//

import Foundation

struct CreateEventResponse: Codable {
    let success: Bool
    let message: String
}

// MARK: - Place Models

struct PlacePrediction: Codable {
    let placeId: String?
    let description: String?
    let mainText: String?
    let secondaryText: String?
    let lat: Double?
    let lng: Double?

    enum CodingKeys: String, CodingKey {
        case placeId = "place_id"
        case description
        case mainText = "main_text"
        case secondaryText = "secondary_text"
        case lat, lng
    }
}

struct PlaceSuggestionsResponse: Codable {
    let success: Bool
    let data: [PlacePrediction]?
}

struct PlaceDetails: Codable {
    let placeId: String?
    let name: String?
    let address: String?
    let lat: Double?
    let lng: Double?

    enum CodingKeys: String, CodingKey {
        case placeId = "place_id"
        case name, address, lat, lng
    }
}

struct PlaceDetailsResponse: Codable {
    let success: Bool
    let data: PlaceDetails?
}

class CreateEventVM {

    var onSuccess: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onColorTags: (([ColorTag]) -> Void)?
    var onLookups: ((LookupData) -> Void)?
    var onEventDetail: ((EventDetailFull) -> Void)?
    var onDeleted: (() -> Void)?
    var onPlaceSuggestions: (([PlacePrediction]) -> Void)?
    var onPlaceDetails: ((PlaceDetails) -> Void)?

    // MARK: - Create Event

    func createEvent(params: [String: String], files: [MultipartFile]) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.uploadMultipart(
            urlString: .events,
            method: "POST",
            needUserToken: true,
            parameters: params,
            files: files
        ) { [weak self] result in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            switch result {
            case .success(let data):
                if let response = try? JSONDecoder().decode(CreateEventResponse.self, from: data) {
                    if response.success { self.onSuccess?(response.message) }
                    else { self.onError?(response.message) }
                } else { self.onError?("Failed to parse response") }
            case .failure(let error):
                self.onError?(error.localizedDescription)
            }
        }
    }

    // MARK: - Update Event

    func updateEvent(eventId: Int, params: [String: String], files: [MultipartFile]) {
        var multipartParams = params
        multipartParams["_method"] = "PATCH"
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.uploadMultipart(
            urlString: .events,
            pathComponent: "/\(eventId)",
            method: "POST",
            needUserToken: true,
            parameters: multipartParams,
            files: files
        ) { [weak self] result in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            switch result {
            case .success(let data):
                if let response = try? JSONDecoder().decode(CreateEventResponse.self, from: data) {
                    if response.success { self.onSuccess?(response.message) }
                    else { self.onError?(response.message) }
                } else { self.onError?("Failed to parse response") }
            case .failure(let error):
                self.onError?(error.localizedDescription)
            }
        }
    }

    // MARK: - Delete Event

    func deleteEvent(eventId: Int) {
        APIClient.sharedInstance.showIndicator()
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
        APIClient.sharedInstance.showIndicator()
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
            url: .getGeneral,
            parameters: [:],
            needUserToken: false,
            responseType: MasterDataResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, _, _ in
            guard let self = self else { return }
            if let response = response, response.success == true {
                let tags = response.data?.colorTags?.map { master in
                    ColorTag(id: master.id, key: master.key, label: master.label, hex: master.hexCode, emoji: master.emoji)
                } ?? []
                self.onColorTags?(tags)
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

    // MARK: - Places Autocomplete

    func searchPlaces(query: String) {
        guard !query.isEmpty else { return }
        APIClient.sharedInstance.request(
            method: .get,
            url: .placesAutocomplete,
            parameters: ["q": query],
            needUserToken: true,
            responseType: PlaceSuggestionsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, _, _ in
            guard let self = self else { return }
            if let predictions = response?.data {
                self.onPlaceSuggestions?(predictions)
            }
        }
    }

    // MARK: - Place Details

    func getPlaceDetails(placeId: String) {
        APIClient.sharedInstance.request(
            method: .get,
            url: .placesDetails,
            parameters: ["place_id": placeId],
            needUserToken: true,
            responseType: PlaceDetailsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, _, _ in
            guard let self = self else { return }
            if let detail = response?.data {
                self.onPlaceDetails?(detail)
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

    // MARK: - Add Users to Existing Event (POST /events/{id}/users)

    func addEventUsers(eventId: Int, userIds: [Int], emails: [String],
                       completion: @escaping (Bool, String?) -> Void) {
        var params: [String: Any] = [:]
        if !userIds.isEmpty { params["members"] = userIds }
        if !emails.isEmpty { params["external_emails"] = emails }
        APIClient.sharedInstance.request(
            method: .post,
            url: .events,
            parameters: params,
            pathComponent: "/\(eventId)/users",
            needUserToken: true,
            responseType: CreateEventResponse.self,
            parameterEncoding: .json
        ) { response, error, _ in
            if let error = error { completion(false, error); return }
            completion(response?.success == true, response?.message)
        }
    }

    // MARK: - Remove User from Event (DELETE /events/{id}/users/{userId})

    func removeEventUser(eventId: Int, userId: Int,
                         completion: @escaping (Bool, String?) -> Void) {
        APIClient.sharedInstance.request(
            method: .delete,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)/users/\(userId)",
            needUserToken: true,
            responseType: CreateEventResponse.self,
            parameterEncoding: .json
        ) { response, error, _ in
            if let error = error { completion(false, error); return }
            completion(response?.success == true, response?.message)
        }
    }

    // MARK: - Remove External Invitee (DELETE /events/{id}/external-users, JSON body)

    func removeExternalInvitee(eventId: Int, email: String,
                                completion: @escaping (Bool, String?) -> Void) {
        APIClient.sharedInstance.request(
            method: .delete,
            url: .events,
            parameters: ["email": email],
            pathComponent: "/\(eventId)/external-users",
            needUserToken: true,
            responseType: CreateEventResponse.self,
            parameterEncoding: .json
        ) { response, error, _ in
            if let error = error { completion(false, error); return }
            completion(response?.success == true, response?.message)
        }
    }
}
