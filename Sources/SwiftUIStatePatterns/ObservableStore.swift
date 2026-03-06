import Foundation
import SwiftUI

// MARK: - Core Observable Store Pattern
// The unidirectional data flow pattern that survived 982 SwiftUI sessions.
// State flows down, actions flow up, side effects are isolated.

/// Actions that can be dispatched to modify state.
public protocol Action: Sendable {}

/// Side effects produced by reducers — async work that feeds back into the store.
public enum Effect<A: Action>: Sendable {
    case none
    case action(A)
    case run(@Sendable () async throws -> A?)
}

/// Pure function: (State, Action) -> (State, Effect)
/// No mutation. Returns a new state and optional side effect.
public typealias Reducer<State, A: Action> = @Sendable (State, A) -> (State, Effect<A>)

/// Observable store implementing unidirectional data flow.
/// Views observe `state` via @Observable. Dispatch actions to trigger state changes.
/// Side effects (network, persistence) are isolated in the Effect return value.
@Observable
public final class Store<State: Sendable, A: Action>: @unchecked Sendable {
    public private(set) var state: State
    private let reducer: Reducer<State, A>
    private let middleware: [Middleware<State, A>]

    public init(
        initialState: State,
        reducer: @escaping Reducer<State, A>,
        middleware: [Middleware<State, A>] = []
    ) {
        self.state = initialState
        self.reducer = reducer
        self.middleware = middleware
    }

    @MainActor
    public func dispatch(_ action: A) {
        // Run middleware chain before reducing
        for mw in middleware {
            mw.handle(state: state, action: action)
        }

        let (newState, effect) = reducer(state, action)
        state = newState

        // Process side effects
        switch effect {
        case .none:
            break
        case .action(let followUp):
            dispatch(followUp)
        case .run(let work):
            Task {
                if let resultAction = try? await work() {
                    await MainActor.run {
                        self.dispatch(resultAction)
                    }
                }
            }
        }
    }
}

// MARK: - Middleware

/// Middleware intercepts actions before the reducer processes them.
/// Useful for logging, analytics, and cross-cutting concerns.
public struct Middleware<State, A: Action>: Sendable {
    private let _handle: @Sendable (State, A) -> Void

    public init(handle: @escaping @Sendable (State, A) -> Void) {
        self._handle = handle
    }

    public func handle(state: State, action: A) {
        _handle(state, action)
    }
}

// MARK: - Logging Middleware

public extension Middleware {
    /// Logs every dispatched action to stdout.
    static var logging: Middleware {
        Middleware { _, action in
            print("[Store] Action dispatched: \(action)")
        }
    }
}
