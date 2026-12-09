//
//  CalendarEventsVM.swift
//  Gate Global
//

import Foundation

struct EventScopeFilter {
    var pathId: Int?
    var pathName: String?
    var trackId: Int?
    var trackName: String?
    var destinationId: Int?
    var destinationName: String?
}

class CalendarEventsVM {

    var onSuccess: (([CalendarEventItem]) -> Void)?
    var onError: ((String) -> Void)?

    func load(from: String, to: String, filter: EventScopeFilter) {
        var params: [String: Any] = ["from": from, "to": to]
        if let id = filter.pathId { params["path_id"] = id }
        if let id = filter.trackId { params["track_id"] = id }
        if let id = filter.destinationId { params["destination_id"] = id }

        APIClient.sharedInstance.request(
            method: .get,
            url: .calendarEvents,
            parameters: params,
            needUserToken: true,
            responseType: CalendarEventsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success { self.onSuccess?(response.data ?? []) }
            else { self.onError?(response.message) }
        }
    }
}
