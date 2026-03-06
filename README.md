# SwiftUI State Patterns

Reference patterns for SwiftUI state management at scale, distilled from 982 AI coding sessions.

## Quick Start

```swift
// Add to Package.swift dependencies:
.package(url: "https://github.com/krzemienski/swiftui-state-patterns", from: "0.1.0")
```

## Architecture

Three patterns dominate after 982 sessions:

1. **Observable Store** — Unidirectional data flow with `@Observable`. State flows down, actions flow up, side effects are isolated in `Effect` types.

2. **Navigation State Machine** — Deep linking via a state machine that owns the navigation path. Supports URL resolution, state persistence, and sheet presentation.

3. **ViewModel Pattern** — `@Observable` ViewModels with `LoadingState<T>` wrappers, scoped state for child views, and `TaskTracker` for async lifecycle management.

## Usage

```swift
// Unidirectional store
let store = Store(
    initialState: AppState(),
    reducer: appReducer,
    middleware: [.logging]
)
store.dispatch(.loadData)

// Navigation state machine with deep linking
let nav = NavigationStateMachine(deepLinkResolver: resolver)
nav.push(.serverDetail(id: "srv-001"))
nav.handleDeepLink(url)

// Tracked async tasks (auto-cancel on deinit)
let tracker = TaskTracker()
tracker.track(key: "fetch") { await loadData() }
```

## Files

| File | Description |
|------|-------------|
| `ObservableStore.swift` | Unidirectional data flow store with middleware and effects |
| `NavigationStateMachine.swift` | Navigation state machine with deep linking |
| `ViewModelPattern.swift` | @Observable ViewModel, LoadingState, Dependencies, TaskTracker |

Part of the [Agentic Development](https://github.com/krzemienski/agentic-development-guide) blog series — Post 32.
