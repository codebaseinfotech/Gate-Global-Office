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
    let pagination: StepsPagination?
}

struct StepsPagination: Codable {
    let currentPage: Int?
    let lastPage: Int?
    let perPage: Int?
    let total: Int?

    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case lastPage = "last_page"
        case perPage = "per_page"
        case total
    }
}

struct StepItem: Codable {
    let id: Int?
    let name: String?
    let description: String?
    let status: String?
    let priority: String?
    let isFlagged: Bool?
    let dueAt: String?
    let completedAt: String?
    let hashtag: String?
    let isOverdue: Bool?
    let hasTime: Bool?
    let alert1Minutes: Int?
    let alert2Minutes: Int?
    let repeatEnabled: Bool?
    let repeatFrequency: String?
    let autoCalendarReminder: Bool?
    let steppableType: String?
    let steppableId: Int?
    let parentId: Int?
    let order: Int?
    let substeps: [StepItem]?
    let assignedUsers: [StepAssignedUser]?
    let attachments: [StepAttachment]?
    let folders: [StepFolder]?
    let steppable: StepSteppable?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, description, status, priority, hashtag, attachments, steppable, substeps, folders, order
        case isFlagged = "is_flagged"
        case dueAt = "due_at"
        case completedAt = "completed_at"
        case isOverdue = "is_overdue"
        case hasTime = "has_time"
        case parentId = "parent_id"
        case assignedUsers = "assigned_users"
        case repeatEnabled = "repeat_enabled"
        case repeatFrequency = "repeat_frequency"
        case alert1Minutes = "alert_1_minutes"
        case alert2Minutes = "alert_2_minutes"
        case autoCalendarReminder = "auto_calendar_reminder"
        case steppableType = "steppable_type"
        case steppableId = "steppable_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    /// Returns a copy of the step with only the status replaced.
    func withStatus(_ newStatus: String) -> StepItem {
        StepItem(
            id: id, name: name, description: description, status: newStatus,
            priority: priority, isFlagged: isFlagged, dueAt: dueAt,
            completedAt: completedAt, hashtag: hashtag, isOverdue: isOverdue,
            hasTime: hasTime, alert1Minutes: alert1Minutes, alert2Minutes: alert2Minutes,
            repeatEnabled: repeatEnabled, repeatFrequency: repeatFrequency,
            autoCalendarReminder: autoCalendarReminder, steppableType: steppableType,
            steppableId: steppableId, parentId: parentId, order: order,
            substeps: substeps, assignedUsers: assignedUsers, attachments: attachments,
            folders: folders, steppable: steppable, createdAt: createdAt, updatedAt: updatedAt
        )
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

struct StepFolder: Codable {
    let id: Int?
    let name: String?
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

// Repeat options
struct RepeatOption {
    let label: String
    let apiValue: String

    static let all: [RepeatOption] = [
        RepeatOption(label: "Never",          apiValue: "never"),
        RepeatOption(label: "Hourly",         apiValue: "hourly"),
        RepeatOption(label: "Daily",          apiValue: "daily"),
        RepeatOption(label: "Weekdays",       apiValue: "weekdays"),
        RepeatOption(label: "Weekends",       apiValue: "weekends"),
        RepeatOption(label: "Weekly",         apiValue: "weekly"),
        RepeatOption(label: "Fortnightly",    apiValue: "fortnightly"),
        RepeatOption(label: "Monthly",        apiValue: "monthly"),
        RepeatOption(label: "Every 3 Months", apiValue: "every_3_months"),
        RepeatOption(label: "Every 6 Months", apiValue: "every_6_months"),
        RepeatOption(label: "Yearly",         apiValue: "yearly"),
        RepeatOption(label: "Custom",         apiValue: "custom"),
    ]
}

// Alert options — minutes is the value sent to / received from the API
struct AlertOption {
    let label: String
    let apiValue: String
    let minutes: Int?   // nil = no alert

    static let all: [AlertOption] = [
        AlertOption(label: "None",            apiValue: "none",    minutes: nil),
        AlertOption(label: "5 min before",    apiValue: "5_min",   minutes: 5),
        AlertOption(label: "15 min before",   apiValue: "15_min",  minutes: 15),
        AlertOption(label: "30 min before",   apiValue: "30_min",  minutes: 30),
        AlertOption(label: "1 hour before",   apiValue: "1_hour",  minutes: 60),
        AlertOption(label: "2 hours before",  apiValue: "2_hours", minutes: 120),
        AlertOption(label: "1 day before",    apiValue: "1_day",   minutes: 1440),
        AlertOption(label: "2 days before",   apiValue: "2_days",  minutes: 2880),
        AlertOption(label: "1 week before",   apiValue: "1_week",  minutes: 10080),
        AlertOption(label: "1 month before",  apiValue: "1_month", minutes: 43200),
        AlertOption(label: "Custom",          apiValue: "custom",  minutes: nil),
    ]

    /// Find option matching the given minutes from API response.
    static func option(forMinutes minutes: Int?) -> AlertOption? {
        guard let m = minutes else { return all.first { $0.minutes == nil && $0.apiValue == "none" } }
        return all.first { $0.minutes == m }
    }
}

struct UpdateStepResponse: Codable {
    let success: Bool
    let message: String
}
