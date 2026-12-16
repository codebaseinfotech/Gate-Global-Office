//
//  EventResponseModel.swift
//  Gate Global
//

import Foundation

// MARK: - Events List Response

struct EventsResponse: Codable {
    let success: Bool
    let message: String
    let data: EventsData?
}

struct EventsData: Codable {
    let events: [EventItem]?
    let pagination: EventsPagination?
}

struct EventsPagination: Codable {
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

struct EventItem: Codable {
    let id: Int?
    let title: String?
    let eventType: String?
    let status: String?
    let color: String?
    let dueDate: EventDueDate?
    let scope: EventScope?
    let creator: EventCreatorItem?
    let meeting: EventMeetingItem?
    let result: EventItemResult?
    let assignedUsers: [EventCreatorItem]?
    let externalEmails: [String]?
    let attachments: [EventAttachmentItem]?

    enum CodingKeys: String, CodingKey {
        case id, title, status, color, scope, creator, meeting, result, attachments
        case eventType = "event_type"
        case dueDate = "due_date"
        case assignedUsers = "assigned_users"
        case externalEmails = "external_emails"
    }

    var displayDate: String {
        guard let start = dueDate?.startDate, !start.isEmpty else { return "" }
        return start
    }
}

struct EventItemResult: Codable {
    let isPublished: Bool
    let publishedAt: String?

    enum CodingKeys: String, CodingKey {
        case isPublished = "is_published"
        case publishedAt = "published_at"
    }
}

struct EventMeetingItem: Codable {
    let type: String?
    let provider: String?
    let link: String?
}

struct EventAttachmentItem: Codable {
    let id: Int?
    let fileName: String?
    let documentName: String?
    let mimeType: String?
    let url: String?
    let size: Int?
    let sourceAttachmentId: Int?  // non-nil = vault/internal, nil = external uploaded file

    enum CodingKeys: String, CodingKey {
        case id, url, size
        case fileName = "file_name"
        case documentName = "document_name"
        case mimeType = "mime_type"
        case sourceAttachmentId = "source_attachment_id"
    }
}

struct EventDueDate: Codable {
    let startDate: String?
    let startTime: String?
    let endDate: String?
    let endTime: String?
    let isAllDay: Bool?
    let startsAt: String?
    let endsAt: String?

    enum CodingKeys: String, CodingKey {
        case startDate = "start_date"
        case startTime = "start_time"
        case endDate = "end_date"
        case endTime = "end_time"
        case isAllDay = "is_all_day"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}

struct EventScope: Codable {
    let level: String?
    let path: EventScopeRef?
    let track: EventScopeRef?
    let destination: EventScopeRef?
}

struct EventScopeRef: Codable {
    let id: Int?
    let name: String?
}

struct EventCreatorItem: Codable {
    let id: Int?
    let name: String?
}

// MARK: - Vote Ballot Models (GET /events/{id}/vote)

struct EventBallotResponse: Codable {
    let success: Bool
    let message: String
    let data: EventBallot?
}

struct EventBallot: Codable {
    let id: Int?
    let title: String?
    let description: String?
    let voting: BallotVoting?
    let hasVoted: Bool
    let canVote: Bool
    let questions: [EventQuestion]?
    let myVote: BallotMyVote?

    enum CodingKeys: String, CodingKey {
        case id, title, description, voting, questions
        case hasVoted = "has_voted"
        case canVote = "can_vote"
        case myVote = "my_vote"
    }
}

struct BallotVoting: Codable {
    let startsAt: String?
    let endsAt: String?
    let state: String?

    enum CodingKeys: String, CodingKey {
        case state
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}

struct BallotMyVote: Codable {
    let votedAt: String?
    let answers: [BallotAnswer]?

    enum CodingKeys: String, CodingKey {
        case answers
        case votedAt = "voted_at"
    }
}

struct BallotAnswer: Codable {
    let questionId: Int
    let optionId: Int?
    let label: String?
    let writeInText: String?

    enum CodingKeys: String, CodingKey {
        case label
        case questionId = "question_id"
        case optionId = "option_id"
        case writeInText = "write_in_text"
    }
}

struct EventQuestion: Codable {
    let id: Int?
    let question: String?
    let allowMultiple: Bool
    let options: [EventQuestionOption]?
    let attachments: [EventAttachmentItem]?

    enum CodingKeys: String, CodingKey {
        case id, question, options, attachments
        case allowMultiple = "allow_multiple"
    }
}

struct EventQuestionOption: Codable {
    let id: Int?
    let label: String?
}

// MARK: - Event Detail / Vote Result Models (GET /events/{id})

struct EventDetailResponse: Codable {
    let success: Bool
    let message: String
    let data: EventDetail?
}

struct EventDetail: Codable {
    let id: Int?
    let title: String?
    let status: String?
    let votingState: String?
    let canViewResults: Bool
    let dueDate: EventDueDate?
    let result: EventDetailResult?

    enum CodingKeys: String, CodingKey {
        case id, title, status, result
        case dueDate = "due_date"
        case votingState = "voting_state"
        case canViewResults = "can_view_results"
    }
}

struct EventDetailResult: Codable {
    let isPublished: Bool
    let summary: EventResultSummary?
    let questions: [EventResultQuestion]?

    enum CodingKeys: String, CodingKey {
        case summary, questions
        case isPublished = "is_published"
    }
}

struct EventResultSummary: Codable {
    let voted: Int
    let pending: Int
    let invited: Int
    let participation: Int
}

struct EventResultQuestion: Codable {
    let questionId: Int
    let question: String?
    let allowMultiple: Bool
    let ballots: Int
    let options: [EventResultOption]?

    enum CodingKeys: String, CodingKey {
        case question, ballots, options
        case questionId = "question_id"
        case allowMultiple = "allow_multiple"
    }
}

struct EventResultOption: Codable {
    let optionId: Int
    let label: String?
    let count: Int
    let percent: Int
    let writeInAnswers: [String]?

    enum CodingKeys: String, CodingKey {
        case label, count, percent
        case optionId = "option_id"
        case writeInAnswers = "write_in_answers"
    }
}

// MARK: - Color Tags (GET /v1/color-tags)

struct ColorTagsResponse: Codable {
    let success: Bool
    let message: String
    let data: [ColorTag]?
}

struct ColorTag: Codable {
    let id: Int?
    let key: String?
    let label: String?
    let hex: String?       // mapped from hex_code
    let emoji: String?

    init(id: Int? = nil, key: String? = nil, label: String? = nil, hex: String? = nil, emoji: String? = nil) {
        self.id = id
        self.key = key
        self.label = label
        self.hex = hex
        self.emoji = emoji
    }

    enum CodingKeys: String, CodingKey {
        case id, key, label, emoji
        case hex = "hex_code"
    }
}

// MARK: - Event Types (GET /v1/events/types)

struct EventTypesResponse: Codable {
    let success: Bool
    let message: String
    let data: [EventTypeItem]?
}

struct EventTypeItem: Codable {
    let id: String?
    let name: String?
}

// MARK: - Calendar Events (GET /v1/events/calendar)

struct CalendarEventsResponse: Codable {
    let success: Bool
    let message: String
    let data: [CalendarEventItem]?
}

struct CalendarEventItem: Codable {
    let id: Int?
    let title: String?
    let eventType: String?
    let color: String?
    let dueDate: EventDueDate?
    let scope: EventScope?

    enum CodingKeys: String, CodingKey {
        case id, title, color, scope
        case eventType = "event_type"
        case dueDate = "due_date"
    }
}

// MARK: - Event Detail Full (GET /v1/events/{id} for edit mode)

struct EventDetailFullResponse: Codable {
    let success: Bool
    let message: String
    let data: EventDetailFull?
}

struct EventDetailFull: Codable {
    let id: Int?
    let title: String?
    let eventType: String?
    let status: String?
    let color: String?
    let colorTagKey: String?
    let description: String?
    let canEdit: Bool?
    let createdBy: Int?
    let scope: EventScope?
    let pathId: Int?         // top-level path_id (Android pattern)
    let trackId: Int?        // top-level track_id
    let destinationId: Int?  // top-level destination_id
    let dueDate: EventDueDate?
    let meeting: EventMeetingDetail?
    let repeatFrequency: String?
    let alert1Minutes: Int?
    let alert2Minutes: Int?
    let assignedUsers: [EventCreatorItem]?
    let externalEmails: [String]?
    let attachments: [EventAttachmentItem]?
    let questions: [EventQuestion]?
    let voteSchedule: EventVoteSchedule?

    enum CodingKeys: String, CodingKey {
        case id, title, status, color, description, meeting, attachments, questions, scope
        case eventType = "event_type"
        case colorTagKey = "color_tag_key"
        case canEdit = "can_edit"
        case createdBy = "created_by"
        case pathId = "path_id"
        case trackId = "track_id"
        case destinationId = "destination_id"
        case dueDate = "due_date"
        case repeatFrequency = "repeat_frequency"
        case alert1Minutes = "alert_1_minutes"
        case alert2Minutes = "alert_2_minutes"
        case assignedUsers = "assigned_users"
        case externalEmails = "external_emails"
        case voteSchedule = "vote_schedule"
    }
}

struct EventMeetingDetail: Codable {
    let type: String?
    let provider: String?
    let link: String?
    let location: String?
}

struct EventVoteSchedule: Codable {
    let startsAt: String?
    let endsAt: String?

    enum CodingKeys: String, CodingKey {
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}

// MARK: - Event Scope Users (GET /v1/events/users)
// API returns: { success, message, data: [ {id, name, email}, ... ] }

struct EventScopeUsersResponse: Codable {
    let success: Bool?
    let message: String?
    let data: EventScopeUsersData?

    // Also decode direct-array variant: data: [EventScopeUser]
    private enum CodingKeys: String, CodingKey { case success, message, data }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try? c.decode(Bool.self, forKey: .success)
        message = try? c.decode(String.self, forKey: .message)
        // Try wrapper first, then direct array
        if let wrapped = try? c.decode(EventScopeUsersData.self, forKey: .data) {
            data = wrapped
        } else if let direct = try? c.decode([EventScopeUser].self, forKey: .data) {
            data = EventScopeUsersData(users: direct)
        } else {
            data = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try? c.encode(success, forKey: .success)
        try? c.encode(message, forKey: .message)
        try? c.encode(data, forKey: .data)
    }
}

struct EventScopeUsersData: Codable {
    let users: [EventScopeUser]?
    init(users: [EventScopeUser]?) { self.users = users }
}

struct EventScopeUser: Codable {
    let id: Int?
    let name: String?
    let email: String?
}
