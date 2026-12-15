//
//  AddAttachmentVM.swift
//  Pathrium
//
//  Created by Kenil on 29/06/26.
//

import Foundation

// MARK: - Upload Attachment Response
struct UploadAttachmentResponse: Codable {
    let success: Bool?
    let message: String?
    let data: AttachmentData?
}

struct AttachmentData: Codable {
    let id: Int?
    let fileName: String?
    let filePath: String?
    let mimeType: String?

    enum CodingKeys: String, CodingKey {
        case id
        case fileName = "file_name"
        case filePath = "file_path"
        case mimeType = "mime_type"
    }
}

class AddAttachmentVM {

    var successGenreal: (() -> Void)?
    var failureGenreal: ((String) -> Void)?

    var successLookUps: (() -> Void)?
    var failureLookUps: ((String) -> Void)?

    var successUpload: (() -> Void)?
    var failureUpload: ((String) -> Void)?

    var valueList: [LookupItem] = []
    var companyList: [LookupItem] = []
    var entityList: [LookupItem] = []

    var colorList: [MasterColorTag] = []
    var statusList: [MasterStatus] = []
    
    func getGeneralList() {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .getGeneral,
            parameters: [:],
            needUserToken: false,
            responseType: MasterDataResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failureGenreal?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failureGenreal?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                self.colorList = response.data?.colorTags ?? []
                self.statusList = response.data?.statuses ?? []
                
                self.successGenreal?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failureGenreal?("No response")
            }
        }
    }
    
    func getLockUp() {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .getLookups,
            parameters: [:],
            needUserToken: true,
            responseType: LookupsResponseModel.self,
            parameterEncoding: .url
        ) { [weak self] response, error, statusCode in
            
            guard let self = self else { return }
            
            if let error = error {
                APIClient.sharedInstance.hideIndicator()
                self.failureLookUps?(error)
                return
            }
            
            guard let response = response else {
                APIClient.sharedInstance.hideIndicator()
                self.failureLookUps?("No response")
                return
            }
            
            if response.success == true {
                APIClient.sharedInstance.hideIndicator()
                self.valueList = response.data?.attachmentTypes ?? []
                self.companyList = response.data?.companies ?? []
                self.entityList = response.data?.entities ?? []

                self.successLookUps?()
            } else {
                APIClient.sharedInstance.hideIndicator()
                self.failureLookUps?("No response")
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

        // Prepare parameters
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

        // Read file data
        guard let fileData = try? Data(contentsOf: fileURL) else {
            APIClient.sharedInstance.hideIndicator()
            self.failureUpload?("Failed to read file")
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
                        self.successUpload?()
                    } else {
                        self.failureUpload?(response.message ?? "Upload failed")
                    }
                } catch {
                    self.failureUpload?("Failed to parse response")
                }
            case .failure(let error):
                self.failureUpload?(error.localizedDescription)
            }
        }
    }
}
