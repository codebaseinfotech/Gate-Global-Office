//
//  CreatePathVM.swift
//  Pathrium
//
//  Created by Kenil on 29/06/26.
//

import Foundation

// MARK: - Generic Path Action Response
struct CreatePathResponse: Codable {
    let success: Bool?
    let message: String?
}

// MARK: - Folder Response Models
struct CreateFolderResponse: Codable {
    let success: Bool?
    let message: String?
    let data: FolderData?
}

struct FolderData: Codable {
    let id: Int?
    let name: String?
    let type: String?
    let colorTagId: Int?
    let parentId: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, type
        case colorTagId = "color_tag_id"
        case parentId = "parent_id"
    }
}

struct DeleteResponse: Codable {
    let success: Bool?
    let message: String?
}

class CreatePathVM {

    var successPathList: (() -> Void)?
    var failurePathList: ((String) -> Void)?

    var successPathDetails: (() -> Void)?
    var failurePathDetails: ((String) -> Void)?

    var successCreateTrack: (() -> Void)?
    var failureCreateTrack: ((String) -> Void)?

    var successCreatePath: (() -> Void)?
    var failureCreatePath: ((String) -> Void)?

    var successCreateDestinations: (() -> Void)?
    var failureCreateDestinations: ((String) -> Void)?

    var successDeleteMember: (() -> Void)?
    var failureDeleteMember: ((String) -> Void)?

    var successCreateFolder: (() -> Void)?
    var failureCreateFolder: ((String) -> Void)?

    var successUpdateFolder: (() -> Void)?
    var failureUpdateFolder: ((String) -> Void)?

    var successDeleteFolder: (() -> Void)?
    var failureDeleteFolder: ((String) -> Void)?

    var successUploadAttachment: (() -> Void)?
    var failureUploadAttachment: ((String) -> Void)?

    var successDeleteAttachment: (() -> Void)?
    var failureDeleteAttachment: ((String) -> Void)?

    var successUpdatePath: (() -> Void)?
    var failureUpdatePath: ((String) -> Void)?

    var successUpdateAttachment: (() -> Void)?
    var failureUpdateAttachment: ((String) -> Void)?

    var successGetEvents: (([EventItem]) -> Void)?
    var failureGetEvents: ((String) -> Void)?

    var pathList: [PathModel] = []
    var pathDetails: PathDetails?
    var trackDetails: TrackData?

    var pathId: Int = 0
    var track_id: Int = 0
    var destination_id: Int = 0
    
    func getPathList() {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .paths,
            parameters: [:],
            needUserToken: true,
            responseType: PathsResponseModel.self,
            parameterEncoding: .url
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathList?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathList?("No response")
                return
            }
            
            if response.success {
                APIClient.sharedInstance.hideIndicator()
                self.pathList = response.data
                self.successPathList?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathList?(response.message)
            }
        }
    }
    
    func getPathDetails() {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .paths,
            parameters: [:],
            pathComponent: "/\(pathId)",
            needUserToken: true,
            responseType: PathDetailsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathDetails?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathDetails?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                self.pathDetails = response.data
                
                self.successPathDetails?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failurePathDetails?(response.message ?? "")
            }
        }
    }
    
    func createTrackName(name: String) {
        APIClient.sharedInstance.showIndicator()
        
        let parameters: [String: Any] = [
            "path_id": pathId,
            "name": name
        ]
        
        APIClient.sharedInstance.request(
            method: .post,
            url: .createTrack,
            parameters: parameters,
            needUserToken: true,
            responseType: CreateTrackResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateTrack?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateTrack?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                self.trackDetails = response.data
                self.successCreateTrack?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateTrack?(response.message ?? "")
            }
        }
    }
    
    func createPathName(name: String) {
        APIClient.sharedInstance.showIndicator()
        
        let parameters: [String: Any] = [
            "name": name
        ]
        
        APIClient.sharedInstance.request(
            method: .post,
            url: .paths,
            parameters: parameters,
            needUserToken: true,
            responseType: PathDetailsResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreatePath?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreatePath?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                
                self.pathId = response.data?.id ?? 0
                self.successCreatePath?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreatePath?(response.message ?? "")
            }
        }
    }
    
    func createDestinations(name: String) {
        APIClient.sharedInstance.showIndicator()
        
        let parameters: [String: Any] = [
            "track_id": self.track_id,
            "name": name
        ]
        
        APIClient.sharedInstance.request(
            method: .post,
            url: .createDestinations,
            parameters: parameters,
            needUserToken: true,
            responseType: CreateTrackResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateDestinations?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateDestinations?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                
                self.pathId = response.data?.pathId ?? 0
                self.successCreateDestinations?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failureCreateDestinations?(response.message ?? "")
            }
        }
    }
    
    func removeMember(userIds: Int, pathId: Int) {

        APIClient.sharedInstance.showIndicator()

        let params: [String: Any] = [
            "shareable_type": "path",
            "shareable_id": pathId,
            "user_id": userIds
        ]

        APIClient.sharedInstance.request(
            method: .delete,
            url: .removeMemeberToPath,
            parameters: params,
            needUserToken: true,
            responseType: RemoveMemberResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in

            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            if let error = error {
                self.failureDeleteMember?(error)
                return
            }

            guard let response = response else {
                self.failureDeleteMember?("No response")
                return
            }

            if response.success == true {
                self.successDeleteMember?()
            } else {
                self.failureDeleteMember?(response.message ?? "")
            }
        }
    }

    // MARK: - Create Folder API
    func createFolder(
        targetType: String,
        targetId: Int,
        folderName: String,
        folderType: String?,
        parentFolderId: Int?,
        colorTagId: Int?
    ) {
        APIClient.sharedInstance.showIndicator()

        var params: [String: Any] = [
            "folderable_type": targetType,
            "folderable_id": targetId,
            "name": folderName
        ]

        if let folderType = folderType {
            params["type"] = folderType
        }

        if let parentFolderId = parentFolderId {
            params["parent_id"] = parentFolderId
        }

        if let colorTagId = colorTagId {
            params["color_tag_id"] = colorTagId
        }

        APIClient.sharedInstance.request(
            method: .post,
            url: .folders,
            parameters: params,
            needUserToken: true,
            responseType: CreateFolderResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in

            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            if let error = error {
                self.failureCreateFolder?(error)
                return
            }

            guard let response = response else {
                self.failureCreateFolder?("No response")
                return
            }

            if response.success == true {
                self.successCreateFolder?()
            } else {
                self.failureCreateFolder?(response.message ?? "Failed to create folder")
            }
        }
    }

    // MARK: - Update Folder API
    func updateFolder(
        folderId: Int,
        name: String,
        type: String?,
        parentFolderId: Int?,
        colorTagId: Int?
    ) {
        APIClient.sharedInstance.showIndicator()

        var params: [String: Any] = [
            "name": name
        ]

        if let type = type {
            params["type"] = type
        }

        if let parentFolderId = parentFolderId {
            params["parent_id"] = parentFolderId
        }

        if let colorTagId = colorTagId {
            params["color_tag_id"] = colorTagId
        }

        APIClient.sharedInstance.request(
            method: .put,
            url: .folders,
            parameters: params,
            pathComponent: "/\(folderId)",
            needUserToken: true,
            responseType: CreateFolderResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in

            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            if let error = error {
                self.failureUpdateFolder?(error)
                return
            }

            guard let response = response else {
                self.failureUpdateFolder?("No response")
                return
            }

            if response.success == true {
                self.successUpdateFolder?()
            } else {
                self.failureUpdateFolder?(response.message ?? "Failed to update folder")
            }
        }
    }

    // MARK: - Delete Folder API
    func deleteFolder(folderId: Int) {
        APIClient.sharedInstance.showIndicator()

        APIClient.sharedInstance.request(
            method: .delete,
            url: .folders,
            parameters: [:],
            pathComponent: "/\(folderId)",
            needUserToken: true,
            responseType: DeleteResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in

            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            if let error = error {
                self.failureDeleteFolder?(error)
                return
            }

            guard let response = response else {
                self.failureDeleteFolder?("No response")
                return
            }

            if response.success == true {
                self.successDeleteFolder?()
            } else {
                self.failureDeleteFolder?(response.message ?? "Failed to delete folder")
            }
        }
    }

    // MARK: - Upload Attachment API
    func uploadAttachment(
        targetType: String,
        targetId: Int,
        folderId: Int?,
        companyId: Int,
        entityId: Int,
        attachmentTypeId: Int,
        documentReferenceNumber: String,
        documentDate: String,
        dueDate: String?,
        expiryDate: String?,
        colorTagId: Int?,
        documentStatusId: Int?,
        fileURL: URL,
        fileName: String,
        mimeType: String?
    ) {
        APIClient.sharedInstance.showIndicator()

        var params: [String: String] = [
            "attachable_type": targetType,
            "attachable_id": "\(targetId)",
            "company_id": "\(companyId)",
            "entity_id": "\(entityId)",
            "attachment_type_id": "\(attachmentTypeId)",
            "document_reference_number": documentReferenceNumber,
            "document_date": documentDate
        ]

        if let folderId = folderId {
            params["folder_id"] = "\(folderId)"
        }

        if let dueDate = dueDate {
            params["due_date"] = dueDate
        }

        if let expiryDate = expiryDate {
            params["expiry_date"] = expiryDate
        }

        if let colorTagId = colorTagId {
            params["color_tag_id"] = "\(colorTagId)"
        }

        if let documentStatusId = documentStatusId {
            params["document_status_id"] = "\(documentStatusId)"
        }

        guard let fileData = try? Data(contentsOf: fileURL) else {
            APIClient.sharedInstance.hideIndicator()
            self.failureUploadAttachment?("Failed to read file")
            return
        }

        let file = MultipartFile(
            key: "file",
            fileName: fileName,
            data: fileData,
            mimeType: mimeType ?? "application/octet-stream"
        )

        APIClient.sharedInstance.uploadMultipart(
            urlString: .attachments,
            method: "POST",
            needUserToken: true,
            parameters: params,
            files: [file]
        ) { [weak self] result in
            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            switch result {
            case .success(let data):
                do {
                    let response = try JSONDecoder().decode(UploadAttachmentResponse.self, from: data)
                    if response.success == true {
                        self.successUploadAttachment?()
                    } else {
                        self.failureUploadAttachment?(response.message ?? "Upload failed")
                    }
                } catch {
                    self.failureUploadAttachment?("Failed to parse response")
                }
            case .failure(let error):
                self.failureUploadAttachment?(error.localizedDescription)
            }
        }
    }

    // MARK: - Delete Attachment API
    func deleteAttachment(attachmentId: Int) {
        APIClient.sharedInstance.showIndicator()

        APIClient.sharedInstance.request(
            method: .delete,
            url: .attachments,
            parameters: [:],
            pathComponent: "/\(attachmentId)",
            needUserToken: true,
            responseType: DeleteResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, statusCode in

            guard let self = self else { return }

            APIClient.sharedInstance.hideIndicator()

            if let error = error {
                self.failureDeleteAttachment?(error)
                return
            }

            guard let response = response else {
                self.failureDeleteAttachment?("No response")
                return
            }

            if response.success == true {
                self.successDeleteAttachment?()
            } else {
                self.failureDeleteAttachment?(response.message ?? "Failed to delete attachment")
            }
        }
    }

    // MARK: - Update Path
    func updatePath(pathId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .put,
            url: .paths,
            parameters: params,
            pathComponent: "/\(pathId)",
            needUserToken: true,
            responseType: CreatePathResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.failureUpdatePath?(error); return }
            guard let response = response else { self.failureUpdatePath?("No response"); return }
            if response.success == true { self.successUpdatePath?() }
            else { self.failureUpdatePath?(response.message ?? "Failed") }
        }
    }

    // MARK: - Update Attachment
    func updateAttachment(attachmentId: Int, params: [String: Any]) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .put,
            url: .attachments,
            parameters: params,
            pathComponent: "/\(attachmentId)",
            needUserToken: true,
            responseType: DeleteResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.failureUpdateAttachment?(error); return }
            guard let response = response else { self.failureUpdateAttachment?("No response"); return }
            if response.success == true { self.successUpdateAttachment?() }
            else { self.failureUpdateAttachment?(response.message ?? "Failed") }
        }
    }

    // MARK: - Get Events
    func getEvents(type: String, id: Int) {
        APIClient.sharedInstance.request(
            method: .get,
            url: .events,
            parameters: ["\(type)_id": id],
            pathComponent: "",
            needUserToken: true,
            responseType: EventsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            guard let self = self else { return }
            if let error = error { self.failureGetEvents?(error); return }
            guard let response = response else { self.failureGetEvents?("No response"); return }
            if response.success { self.successGetEvents?(response.data?.events ?? []) }
            else { self.failureGetEvents?(response.message) }
        }
    }

    // MARK: - Helper to get current target
    func getCurrentTarget() -> (type: String, id: Int)? {
        if destination_id > 0 {
            return ("destination", destination_id)
        } else if track_id > 0 {
            return ("track", track_id)
        } else if pathId > 0 {
            return ("path", pathId)
        }
        return nil
    }

}
