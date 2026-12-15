//
//  Constants.swift
//  Qadsia Club
//
//  Created by Kenil on 05/02/26.
//

import Foundation

enum AppEnviroment {
    case live
    case dev
}

let current: AppEnviroment = .dev


// ************************* LIVE ***********************
let BASE_URL = current == .live ? "https://ggodev.si-kw.com/api/" : "https://ggodev.si-kw.com/api/"

enum APIEndPoint: String {
    case login = "v1/auth/login"
    case sendOtp = "v1/auth/send-otp"
    case verifyOtp = "v1/auth/verify-otp"
    case logout = "v1/auth/logout"
    case paths = "v1/paths"
    case createTrack = "v1/tracks"
    case createDestinations = "v1/destinations"
    case getUser = "v1/users"
    case addMemeberToPath = "v1/member/add"
    case removeMemeberToPath = "v1/member/remove"
    case getGeneral = "v1/general"
    case getLookups = "v1/lookups"
    // Attachment APIs (POST/PUT/DELETE use same base URL with pathComponent)
    case attachments = "v1/attachments"
    // Folder APIs (POST/PUT/DELETE use same base URL with pathComponent)
    case folders = "v1/vault/folders"
    // Internal Vault picker
    case internalAttachmentsSearch = "v1/internal-attachments/search"
    // Steps
    case steps = "v1/steps"
    // Sub-steps (update/delete via their own endpoint, separate from parent steps)
    case substeps = "v1/substeps"
    // Events
    case events = "v1/events"
    // Event types (Meeting / Reminder / Vote)
    case eventTypes = "v1/events/types"
    // Color tags for event colour picker
    case colorTags = "v1/color-tags"
    // Calendar view  (GET ?from=&to=&path_id=&track_id=&destination_id=)
    case calendarEvents = "v1/events/calendar"
    // Place autocomplete (GET ?q=<query>)
    case placesAutocomplete = "v1/places/autocomplete"
    // Place details (GET ?place_id=<id>)
    case placesDetails = "v1/places/details"
    // Event-scoped user list (GET ?path_id=&track_id=&destination_id=)
    case eventsUsers = "v1/events/users"
}
