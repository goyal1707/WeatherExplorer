//
//  DashboardView.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import SwiftUI

struct DashboardView: View {
    @State private var viewModel = DashboardViewModel()

    // MARK: - Background

    /// `isDay` comes from the API and reflects the selected city's local time, not the device's.
    private var backgroundColors: [Color] {
        let isDay = viewModel.current?.isDay ?? true    // Default to the day palette until data loads
        return isDay
            ? [Color.blue.opacity(0.85), Color.cyan.opacity(0.35)]
            : [Color(red: 0.04, green: 0.07, blue: 0.20), Color(red: 0.15, green: 0.20, blue: 0.40)]
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            LinearGradient(colors: backgroundColors,
                            startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    SearchBarView(text: $viewModel.searchText)

                    if !viewModel.searchResults.isEmpty {
                        SearchResultsView(cities: viewModel.searchResults) { city in
                            Task { await viewModel.select(city) }
                        }
                    } else if viewModel.noResultsFound {
                        Text("No cities found")
                            .foregroundStyle(.white)
                            .padding(.top, 40)
                    } else {
                        weatherContent
                    }
                }
                .padding()
            }
        }
        // Load the default city's weather on first appearance
        .task { await viewModel.loadWeather() }
        // Debounce: when searchText changes, SwiftUI cancels the previous task and starts a new one
        .task(id: viewModel.searchText) { await viewModel.updateSearchResults() }
    }

    // MARK: - Weather Content

    /// Exactly one of: error banner, weather data, or loading indicator.
    @ViewBuilder
    private var weatherContent: some View {
        if let message = viewModel.errorMessage {
            ErrorBannerView(message: message) {
                Task { await viewModel.loadWeather() }
            }
        } else if let current = viewModel.current {
            WeatherHeaderView(city: viewModel.city, current: current)
            ActivitySuitabilityCard(scores: viewModel.scores)
            WeeklyForecastView(days: viewModel.forecast)
        } else {
            ProgressView()
                .tint(.white)
                .padding(.top, 60)
        }
    }
}

#Preview {
    DashboardView()
}
