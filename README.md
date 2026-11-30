# WeatherExplorer

A native iOS app that lets you search for any city and see how suitable the next 7 days are for **skiing**, **surfing**, **outdoor sightseeing**, and **indoor sightseeing**, ranked from best to worst.

Built with SwiftUI, MVVM, and Swift Concurrency. Data comes from two Open-Meteo APIs: Geocoding and Forecast.

---

## Features

- City search with debounced, cancellable requests (search-as-you-type)
- Current weather: temperature, condition, daily high/low, feels-like
- 7-day forecast strip
- Activity Suitability card: four activities ranked by a 0-10 score, each with a short summary and the best day of the week
- Day/night background based on the **selected city's local time**, not the device's
- Loading, empty ("No cities found"), and error states with a Retry action
- Unit tests for the scoring engine and score formatting

---

## Requirements

| Item | Version |
|---|---|
| Xcode | 15 or later |
| iOS deployment target | 17.0 or later (uses the `@Observation` framework) |
| Language | Swift 5.9+ |
| Dependencies | None (Foundation, SwiftUI, Observation only) |

---

## Getting Started

1. Clone the repository.
2. Open `WeatherExplorer.xcodeproj` in Xcode.
3. Select an iPhone simulator and press **Cmd + R**.
4. Run the tests with **Cmd + U**.

The app launches with **Manali, Himachal Pradesh** as the default city.

---

## Architecture

The app follows **MVVM** with a separate service layer. Dependencies are injected through protocols so each layer can be tested in isolation.

```
View  ->  ViewModel  ->  Service (protocol)  ->  APIClient (protocol)  ->  Open-Meteo
                |
                +->  ActivityScoringEngine (pure logic)
```

| Layer | Responsibility |
|---|---|
| **Views** | Render state only. No business logic. Small, single-purpose SwiftUI views. |
| **ViewModel** | `DashboardViewModel` owns all screen state and actions (load, search, select). Marked `@MainActor` so UI state is always mutated on the main thread. |
| **Services** | `GeocodingService` and `WeatherService` fetch data and map it to domain models. Both depend on `APIClientProtocol`. |
| **Networking** | `APIClient` wraps `URLSession`. `APIError` centralizes error cases with user-friendly messages. |
| **Models** | App-level types (`City`, `WeatherForecast`, `DailyForecast`, `CurrentWeather`, `ActivityScore`). Independent of the API's JSON shape. |
| **DTOs** | `ForecastResponse` and `GeocodingResponse` mirror the raw JSON. Mapping to models happens in one place (`WeatherForecast+Mapping`). |
| **Scoring** | `ActivityScoringEngine` is a pure struct with no UI or network dependencies, which keeps it easy to unit test. |

### Key design decisions

- **Protocols for services and the API client.** The ViewModel depends on `GeocodingServiceProtocol` and `WeatherServiceProtocol`, so tests can inject fakes without touching the network.
- **DTOs are separate from domain models.** API naming (`temperature_2m`) and nullability stay at the boundary. The rest of the app uses clean models.
- **UI concerns stay out of Models.** SF Symbol names and score colors are provided by extensions in the View layer.
- **Debounce via structured concurrency.** The view uses `.task(id: searchText)`, which cancels the previous task on every keystroke. The ViewModel waits 400 ms before calling the API. `URLError.cancelled` is rethrown as `CancellationError` so cancelled searches are ignored instead of shown as errors.
- **City-local time.** The forecast request uses `timezone=auto`, and `is_day` from the API drives the background, so a night-time city looks like night regardless of the phone's clock.

---

## Project Structure

```
WeatherExplorer
├── App
│   └── WeatherExplorerApp.swift
├── Models
│   ├── City.swift
│   ├── WeatherForecast.swift
│   ├── DailyForecast.swift
│   ├── CurrentWeather.swift
│   ├── ActivityScore.swift            (ScoreLevel, DayScore, ActivityScore)
│   ├── SampleData.swift               (default city)
│   └── Extensions
│       └── ActivityScore+ScoreText.swift
├── ViewModels
│   └── DashboardViewModel.swift
├── Views
│   ├── DashboardView.swift
│   ├── SearchBarView.swift
│   ├── SearchResultsView.swift
│   ├── WeatherHeaderView.swift
│   ├── ActivitySuitabilityCard.swift
│   ├── ActivityRowView.swift
│   ├── WeeklyForecastView.swift
│   ├── ErrorBannerView.swift
│   └── Extensions
│       └── WeatherCondition+Symbol.swift
├── Services
│   ├── APIClient.swift
│   ├── APIError.swift
│   ├── OpenMeteoEndpoint.swift
│   ├── GeocodingService.swift
│   ├── WeatherService.swift
│   ├── WeatherForecast+Mapping.swift
│   ├── ActivityScoringEngine.swift
│   └── DTOs
│       ├── ForecastResponse.swift
│       └── GeocodingResponse.swift
└── WeatherExplorerTests
    ├── ActivityScoringEngineTests.swift
    └── WeatherExplorerTests.swift
```

> Folder names reflect the logical grouping; adjust to match the Xcode project if they differ.

---

## Data Flow

1. On launch, `DashboardViewModel.loadWeather()` fetches the forecast for the default city.
2. `WeatherService` builds the request via `OpenMeteoEndpoint`, calls `APIClient`, decodes `ForecastResponse`, and maps it to `WeatherForecast`.
3. The ViewModel passes the daily forecast and the city's elevation to `ActivityScoringEngine.rankedScores`, which returns activities sorted best to worst.
4. When the user types, `updateSearchResults()` waits 400 ms, then calls `GeocodingService`. Selecting a result clears stale data and reloads the weather for the new city.

### APIs used

| API | Purpose |
|---|---|
| `geocoding-api.open-meteo.com/v1/search` | City search (name, region, country, coordinates, elevation) |
| `api.open-meteo.com/v1/forecast` | Current conditions, 7-day daily data, and hourly snow depth |

The forecast request asks for `forecast_days=7`, `timezone=auto`, and `hourly=snow_depth`. Hourly snow depth is reduced to a per-day maximum during mapping.

---

## Scoring Logic

Each activity gets a score from 0 to 10 per day (clamped, rounded to one decimal). The 7-day score is the **average** of the daily scores. Rules are simple threshold-based points systems, not weighted formulas, so every score is easy to explain.

| Level | Score |
|---|---|
| Excellent | 8 or above |
| Good | 5 up to 8 |
| Poor | below 5 |

### Skiing

- **Gate 1:** needs at least 5 cm of snow on the ground or 2 cm of fresh snowfall, otherwise 0.
- **Gate 2:** needs a max temperature below 10 °C, otherwise 0.
- **Base score** from snow depth: 30 cm+ = 7, 15-30 cm = 5, 5-15 cm = 3, otherwise 2.
- **Bonus:** fresh snowfall (+1 for 2 cm+, +2 for 10 cm+) and cold temperatures (+1 at 2 °C or below).
- **Penalty:** strong wind (-2 above 30 km/h, -4 above 50 km/h).

### Surfing (estimate)

- The Marine API is intentionally not used, so wave height is unavailable. **Wind speed is used as a proxy** for wave quality.
- Only places at or below **30 m elevation** are treated as coastal. Inland locations return N/A.
- Thunderstorms score 0.
- Base score by wind: calm (< 8 km/h) = 0, building = 3-5, ideal (20-35 km/h) = 7, choppy = 4, blown out = 1.
- Penalties for heavy rain and cold temperatures.
- Capped at 7, because without wave data the result cannot honestly be called "excellent". The UI marks it as an estimate.

### Outdoor sightseeing

Starts at 10 and subtracts points for uncomfortable temperature (outside 15-30 °C), rain amount (with probability as a fallback), strong wind, and severe conditions (thunderstorm, rain, snow, fog, drizzle).

### Indoor sightseeing

The inverse of outdoor: `6 + 0.4 * (10 - outdoor)`. A perfect outdoor day gives indoor 6, a terrible one gives 10.

---

## Assumptions

- The default city on launch is **Manali**.
- "Next 7 days" on the Activity Suitability card is a **static label**. The score represents the 7-day average, with the best day shown in each summary.
- A city is considered coastal when its elevation is 30 m or lower. The Forecast API has no coastal flag, and elevation comes from geocoding (falling back to the forecast API's elevation).
- Snow depth from the weather model is a point value at the location, so it tends to be lower than at a ski resort higher up. Skiing thresholds are set low for this reason.
- Dates are parsed and displayed in the device time zone, so weekday labels always match the date returned by the API.

---

## Testing

Unit tests live in `ActivityScoringEngineTests` and cover:

- Skiing: warm days, no-snow days, ideal days, and the snowfall fallback when snow depth is missing
- Outdoor and indoor scoring on mild days and during thunderstorms
- Surfing: N/A for inland or unknown elevation, the cap at 7, and flat conditions
- Ranking order (N/A last, descending otherwise) and the 7-day average
- Score text formatting (`9 / 10`, `9.2 / 10`, `N/A`)

Run with **Cmd + U** in Xcode.


## Credits

Weather and geocoding data by [Open-Meteo](https://open-meteo.com/) 
