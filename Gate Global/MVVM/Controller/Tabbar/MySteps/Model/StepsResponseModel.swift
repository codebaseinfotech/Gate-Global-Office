//
//  StepsResponseModel.swift
//  Gate Global
//

import Foundation

struct StepsListResponse: Codable {
    let success: Bool
    let message: String
    let data: StepsData?
}

struct StepsData: Codable {
    let steps: [StepItem]?
}

struct StepItem: Codable {
    let id: Int?
    let name: String?
    let description: String?
    let status: String?
    let dueAt: String?
    let assignedUsers: [StepAssignedUser]?
    let attachments: [StepAttachment]?
    let steppable: StepSteppable?

    enum CodingKeys: String, CodingKey {
        case id, name, description, status
        case dueAt = "due_at"
        case assignedUsers = "assigned_users"
        case attachments
        case steppable
    }

    var statusLabel: String {
        switch status {
        case "pending":      return "Pending"
        case "in_progress":  return "In Progress"
        case "review":       return "Review"
        case "done":         return "Done"
        case "on_hold":      return "On Hold"
        case "overdue":      return "Overdue"
        case "cancelled":    return "Cancelled"
        case "rescheduled":  return "Rescheduled"
        case "transferred":  return "Transferred"
        default:             return status?.capitalized ?? ""
        }
    }

    var formattedDueDate: String {
        guard let dueAt = dueAt, !dueAt.isEmpty else { return "" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: dueAt)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: dueAt)
        }
        guard let parsed = date else { return dueAt }
        let cal = Calendar.current
        let day = cal.component(.day, from: parsed)
        let suffix: String
        switch day {
        case 11, 12, 13: suffix = "th"
        case _ where day % 10 == 1: suffix = "st"
        case _ where day % 10 == 2: suffix = "nd"
        case _ where day % 10 == 3: suffix = "rd"
        default: suffix = "th"
        }
        let monthYear = DateFormatter()
        monthYear.dateFormat = "MMM yy"
        return "\(day)\(suffix) \(monthYear.string(from: parsed))"
    }
}

struct StepAssignedUser: Codable {
    let id: Int?
    let name: String?
    let email: String?
}

struct StepAttachment: Codable {
    let id: Int?
    let fileName: String?
    let documentName: String?
    let url: String?

    enum CodingKeys: String, CodingKey {
        case id
        case fileName = "file_name"
        case documentName = "document_name"
        case url
    }

    var displayName: String {
        return documentName ?? fileName ?? ""
    }
}

struct StepSteppable: Codable {
    let id: Int?
    let name: String?
    let type: String?
}

struct UpdateStepStatusResponse: Codable {
    let success: Bool
    let message: String
}

// Status options for the picker
struct StepStatusOption {
    let label: String
    let apiValue: String

    static let all: [StepStatusOption] = [
        StepStatusOption(label: "Pending",     apiValue: "pending"),
        StepStatusOption(label: "In Progress", apiValue: "in_progress"),
        StepStatusOption(label: "Review",      apiValue: "review"),
        StepStatusOption(label: "Done",        apiValue: "done"),
        StepStatusOption(label: "On Hold",     apiValue: "on_hold"),
        StepStatusOption(label: "Overdue",     apiValue: "overdue"),
        StepStatusOption(label: "Cancelled",   apiValue: "cancelled"),
        StepStatusOption(label: "Rescheduled", apiValue: "rescheduled"),
        StepStatusOption(label: "Transferred", apiValue: "transferred"),
    ]
}
