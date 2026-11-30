//
//  DashboardViewModel.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation
import Observation

/// Holds the dashboard's entire state and actions. Views only read from this class.
/// `@MainActor` keeps all UI state mutations on the main thread.
@MainActor
@Observable
final class DashboardViewModel {

    // MARK: - State

    var city: City = .sample                 // Assumption: Manali is the default city on launch
    var current: CurrentWeather?             // nil until the first load completes
    var forecast: [DailyForecast] = []
    var errorMessage: String?

    // Until then these are placeholders and may not reflect actual conditions.
    var scores: [ActivityScore] = []

    var searchText = ""
    var searchResults: [City] = []
    var noResultsFound = false

    // MARK: - Dependencies

    // Injected as protocols so tests can supply fake services
    private let geocodingService: GeocodingServiceProtocol
    private let weatherService: WeatherServiceProtocol
    private let scoringEngine = ActivityScoringEngine()

    init(geocodingService: GeocodingServiceProtocol = GeocodingService(),
         weatherService: WeatherServiceProtocol = WeatherService()) {
        self.geocodingService = geocodingService
        self.weatherService = weatherService
    }

    // MARK: - Actions

    /// Loads weather and recomputes activity scores for the current city.
    func loadWeather() async {
        errorMessage = nil
        do {
            let result = try await weatherService.fetchForecast(for: city)
            current = result.current
            forecast = result.daily
            scores = scoringEngine.rankedScores(
                forecast: result.daily,
                elevation: city.elevation ?? result.elevation    // Fall back to the forecast API's elevation if geocoding has none
            )
        } catch is CancellationError {
            // Task was cancelled (e.g. view disappeared). Not a user-facing error.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Runs whenever the search text changes. The view's `.task(id:)` cancels the previous run,
    /// which is what makes the debounce below work.
    func updateSearchResults() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else {
            searchResults = []
            noResultsFound = false
            return
        }
        do {
            // Debounce: only call the API if the user pauses typing for 400 ms.
            // A new keystroke cancels this task, and the sleep throws CancellationError.
            try await Task.sleep(for: .milliseconds(400))
            searchResults = try await geocodingService.searchCities(matching: query)
            noResultsFound = searchResults.isEmpty
        } catch is CancellationError {
            // Superseded by a newer search. Ignore.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Switches to the selected city and reloads its weather.
    func select(_ newCity: City) async {
        city = newCity
        searchText = ""
        searchResults = []
        noResultsFound = false
        current = nil          // Clear stale data so the previous city's weather isn't shown while loading
        forecast = []
        scores = []
        await loadWeather()
    }
}
