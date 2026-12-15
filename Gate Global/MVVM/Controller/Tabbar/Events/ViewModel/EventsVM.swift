//
//  EventsVM.swift
//  Gate Global
//

import Foundation

class EventsVM {

    private(set) var events: [EventItem] = []
    var onSuccess: (() -> Void)?
    var onError: ((String) -> Void)?

    // Delete
    var onDeleteSuccess: ((String) -> Void)?

    // Ballot (vote) fetch
    var onBallotSuccess: ((EventBallot) -> Void)?
    var onBallotError: ((String) -> Void)?

    // Event detail (results) fetch
    var onDetailSuccess: ((EventDetail) -> Void)?
    var onDetailError: ((String) -> Void)?

    // Pagination state
    private var currentPage = 0
    private var lastPage = 1
    private var isLoading = false
    private var currentSearch: String?
    private var currentEventType: String?
    private var currentFilter: EventFilter = .empty

    var canLoadMore: Bool { !isLoading && currentPage < lastPage }

    /// Resets to page 1 and fetches fresh data.
    func fetchEvents(search: String? = nil, eventType: String? = nil, filter: EventFilter = .empty) {
        currentSearch = search
        currentEventType = eventType
        currentFilter = filter
        currentPage = 0
        lastPage = 1
        events = []
        onSuccess?()   // immediately tell tableView count is now 0
        loadPage(1)
    }

    /// Appends next page if available.
    func loadNextPage() {
        guard canLoadMore else { return }
        loadPage(currentPage + 1)
    }

    private func loadPage(_ page: Int) {
        guard !isLoading else { return }
        isLoading = true
        var params: [String: Any] = ["page": page]
        if let search = currentSearch, !search.isEmpty { params["search"] = search }
        if let type = currentEventType, !type.isEmpty { params["event_type"] = type }
        if let id = currentFilter.pathId { params["path_id"] = id }
        if let id = currentFilter.trackId { params["track_id"] = id }
        if let id = currentFilter.destinationId { params["destination_id"] = id }
        if let s = currentFilter.status, !s.isEmpty { params["status"] = s }
        if let f = currentFilter.from, !f.isEmpty { params["from"] = f }
        if let t = currentFilter.to, !t.isEmpty { params["to"] = t }
        if page == 1 { APIClient.sharedInstance.showIndicator() }
        APIClient.sharedInstance.request(
            method: .get,
            url: .events,
            parameters: params,
            needUserToken: true,
            responseType: EventsResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            if page == 1 { APIClient.sharedInstance.hideIndicator() }
            guard let self = self else { return }
            self.isLoading = false
            if let error = error {
                self.onError?(error)
                return
            }
            guard let response = response else {
                self.onError?("No response")
                return
            }
            if response.success {
                let newItems = response.data?.events ?? []
                self.currentPage = response.data?.pagination?.currentPage ?? page
                self.lastPage = response.data?.pagination?.lastPage ?? page
                self.events.append(contentsOf: newItems)
                self.onSuccess?()
            } else {
                self.onError?(response.message)
            }
        }
    }

    func deleteEvent(eventId: Int) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .delete,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)",
            needUserToken: true,
            responseType: UpdateStepResponse.self,
            parameterEncoding: .json
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error { self.onError?(error); return }
            guard let response = response else { self.onError?("No response"); return }
            if response.success {
                self.events.removeAll { $0.id == eventId }
                self.onDeleteSuccess?(response.message)
            } else {
                self.onError?(response.message)
            }
        }
    }

    /// Fetches the signed-in user's ballot for a Vote event.
    /// Opens EventVoteVC on success.
    func fetchBallot(eventId: Int) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)/vote",
            needUserToken: true,
            responseType: EventBallotResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error {
                self.onBallotError?(error)
                return
            }
            guard let response = response else {
                self.onBallotError?("No response")
                return
            }
            if response.success, let ballot = response.data {
                self.onBallotSuccess?(ballot)
            } else {
                self.onBallotError?(response.message)
            }
        }
    }

    /// Fetches the full event detail including vote results.
    func fetchEventDetail(eventId: Int) {
        APIClient.sharedInstance.showIndicator()
        APIClient.sharedInstance.request(
            method: .get,
            url: .events,
            parameters: [:],
            pathComponent: "/\(eventId)",
            needUserToken: true,
            responseType: EventDetailResponse.self,
            parameterEncoding: .url
        ) { [weak self] response, error, _ in
            APIClient.sharedInstance.hideIndicator()
            guard let self = self else { return }
            if let error = error {
                self.onDetailError?(error)
                return
            }
            guard let response = response else {
                self.onDetailError?("No response")
                return
            }
            if response.success, let detail = response.data {
                self.onDetailSuccess?(detail)
            } else {
                self.onDetailError?(response.message)
            }
        }
    }
}
