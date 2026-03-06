import Foundation
import SwiftUI

// MARK: - @Observable ViewModel Pattern
// The pattern that replaced @StateObject/@ObservedObject confusion.
// Post-session-414 discovery: @Observable with owned state is the answer.

/// Base protocol for ViewModels using @Observable macro.
/// Replaces the @StateObject vs @ObservedObject confusion from sessions 411-414.
public protocol ViewModelProtocol: AnyObject, Observable {
    associatedtype ViewState
    var viewState: ViewState { get }
}

/// Loading state wrapper — eliminates the "is it loading?" boolean soup.
public enum LoadingState<T: Sendable>: Sendable {
    case idle
    case loading
    case loaded(T)
    case failed(Error)

    public var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    public var value: T? {
        if case .loaded(let v) = self { return v }
        return nil
    }

    public var error: Error? {
        if case .failed(let e) = self { return e }
        return nil
    }
}

// Equatable when T is Equatable
extension LoadingState: Equatable where T: Equatable {
    public static func == (lhs: LoadingState<T>, rhs: LoadingState<T>) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle): return true
        case (.loading, .loading): return true
        case (.loaded(let a), .loaded(let b)): return a == b
        case (.failed, .failed): return true
        default: return false
        }
    }
}

// MARK: - Scoped State

/// Derives a read-only slice of parent state for child views.
/// Prevents child views from depending on the entire parent state tree.
@Observable
public final class ScopedState<Parent, Local> {
    private let parent: Parent
    private let keyPath: KeyPath<Parent, Local>

    public var value: Local {
        parent[keyPath: keyPath]
    }

    public init(_ parent: Parent, keyPath: KeyPath<Parent, Local>) {
        self.parent = parent
        self.keyPath = keyPath
    }
}

// MARK: - Environment Injection Pattern

/// Type-safe dependency container injected via SwiftUI environment.
/// Replaces singletons and service locators discovered in sessions 500-600.
@Observable
public final class Dependencies {
    private var factories: [String: Any] = [:]

    public init() {}

    public func register<T>(_ type: T.Type, factory: @escaping () -> T) {
        let key = String(describing: type)
        factories[key] = factory
    }

    public func resolve<T>(_ type: T.Type) -> T {
        let key = String(describing: type)
        guard let factory = factories[key] as? () -> T else {
            fatalError("No registration found for \(key). Register dependencies before resolving.")
        }
        return factory()
    }
}

// MARK: - Async Task Tracker

/// Tracks in-flight async tasks and cancels them on deinit.
/// Prevents the "task outlives view" crashes from sessions 600-700.
@Observable
public final class TaskTracker {
    private var tasks: [String: Task<Void, Never>] = [:]

    public init() {}

    deinit {
        cancelAll()
    }

    /// Launches a tracked task. Cancels any existing task with the same key.
    public func track(key: String, operation: @escaping @Sendable () async -> Void) {
        tasks[key]?.cancel()
        tasks[key] = Task {
            await operation()
        }
    }

    /// Cancels a specific tracked task.
    public func cancel(key: String) {
        tasks[key]?.cancel()
        tasks[key] = nil
    }

    /// Cancels all tracked tasks.
    public func cancelAll() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
    }
}
