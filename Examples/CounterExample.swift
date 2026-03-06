/// Example: Using the Observable Store with a counter app.
/// Demonstrates unidirectional data flow with side effects.

import SwiftUI
import SwiftUIStatePatterns

// 1. Define your state
struct CounterState: Sendable {
    var count: Int = 0
    var isLoading: Bool = false
    var history: [Int] = []
}

// 2. Define your actions
enum CounterAction: Action {
    case increment
    case decrement
    case reset
    case setCount(Int)
    case fetchRandomNumber
    case randomNumberLoaded(Int)
}

// 3. Write a pure reducer
let counterReducer: Reducer<CounterState, CounterAction> = { state, action in
    switch action {
    case .increment:
        var newState = state
        newState.count += 1
        newState.history = state.history + [newState.count]
        return (newState, .none)

    case .decrement:
        var newState = state
        newState.count -= 1
        newState.history = state.history + [newState.count]
        return (newState, .none)

    case .reset:
        var newState = state
        newState.count = 0
        newState.history = []
        return (newState, .none)

    case .setCount(let value):
        var newState = state
        newState.count = value
        return (newState, .none)

    case .fetchRandomNumber:
        var newState = state
        newState.isLoading = true
        return (newState, .run {
            // Simulate network call
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            return .randomNumberLoaded(Int.random(in: 1...100))
        })

    case .randomNumberLoaded(let value):
        var newState = state
        newState.count = value
        newState.isLoading = false
        newState.history = state.history + [value]
        return (newState, .none)
    }
}

// 4. Create the store and use it in a view
struct CounterView: View {
    let store = Store(
        initialState: CounterState(),
        reducer: counterReducer,
        middleware: [.logging]
    )

    var body: some View {
        VStack(spacing: 20) {
            Text("Count: \(store.state.count)")
                .font(.largeTitle)

            HStack(spacing: 16) {
                Button("-") { store.dispatch(.decrement) }
                Button("Reset") { store.dispatch(.reset) }
                Button("+") { store.dispatch(.increment) }
            }

            Button("Random Number") {
                store.dispatch(.fetchRandomNumber)
            }
            .disabled(store.state.isLoading)

            if !store.state.history.isEmpty {
                Text("History: \(store.state.history.map(String.init).joined(separator: ", "))")
                    .font(.caption)
            }
        }
        .padding()
    }
}
