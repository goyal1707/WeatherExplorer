//
//  DashboardView.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import SwiftUI

struct DashboardView: View {
    @State private var viewModel = DashboardViewModel()
    @FocusState private var isSearchFocused: Bool

    private var backgroundColors: [Color] {
        let isDay = viewModel.current?.isDay ?? true
        return isDay
            ? [Color.blue.opacity(0.85), Color.cyan.opacity(0.35)]
            : [Color(red: 0.04, green: 0.07, blue: 0.20), Color(red: 0.15, green: 0.20, blue: 0.40)]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: backgroundColors,
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    SearchBarView(text: $viewModel.searchText, isFocused: $isSearchFocused)

                    if !viewModel.searchResults.isEmpty {
                        SearchResultsView(cities: viewModel.searchResults) { city in
                            isSearchFocused = false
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
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { isSearchFocused = false }
        }
        .task { await viewModel.loadWeather() }
        // A new search text cancels the previous task, which gives the debounce.
        .task(id: viewModel.searchText) { await viewModel.updateSearchResults() }
    }

    // MARK: - Weather Content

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
