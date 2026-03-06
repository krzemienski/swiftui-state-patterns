import Foundation
import SwiftUI

// MARK: - Navigation State Machine
// Discovered across sessions 411-982: deep linking requires a state machine,
// not a stack of views. The machine owns the path; views render from it.

/// A route in the navigation hierarchy, identified by a hashable value.
public protocol Route: Hashable, Codable, Sendable {}

/// Navigation state machine that owns the full navigation path.
/// Supports deep linking by accepting a URL and resolving it to a route stack.
@Observable
public final class NavigationStateMachine<R: Route> {
    public private(set) var path: [R] = []
    public private(set) var presentedSheet: R?
    public private(set) var presentedFullScreen: R?

    private let deepLinkResolver: DeepLinkResolver<R>?

    public init(deepLinkResolver: DeepLinkResolver<R>? = nil) {
        self.deepLinkResolver = deepLinkResolver
    }

    // MARK: - Stack Operations

    public func push(_ route: R) {
        path.append(route)
    }

    public func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    public func popToRoot() {
        path.removeAll()
    }

    public func popTo(_ route: R) {
        guard let index = path.lastIndex(of: route) else { return }
        path = Array(path.prefix(through: index))
    }

    public func replace(with routes: [R]) {
        path = routes
    }

    // MARK: - Sheet Presentation

    public func presentSheet(_ route: R) {
        presentedSheet = route
    }

    public func dismissSheet() {
        presentedSheet = nil
    }

    public func presentFullScreen(_ route: R) {
        presentedFullScreen = route
    }

    public func dismissFullScreen() {
        presentedFullScreen = nil
    }

    // MARK: - Deep Linking

    /// Resolves a URL into a navigation stack and applies it.
    /// Returns true if the URL was handled.
    @discardableResult
    public func handleDeepLink(_ url: URL) -> Bool {
        guard let resolver = deepLinkResolver else { return false }
        guard let routes = resolver.resolve(url) else { return false }
        path = routes
        return true
    }

    // MARK: - State Persistence

    /// Encodes the current navigation state for restoration.
    public func encodedState() throws -> Data {
        let snapshot = NavigationSnapshot(
            path: path,
            presentedSheet: presentedSheet,
            presentedFullScreen: presentedFullScreen
        )
        return try JSONEncoder().encode(snapshot)
    }

    /// Restores navigation state from encoded data.
    public func restore(from data: Data) throws {
        let snapshot = try JSONDecoder().decode(NavigationSnapshot<R>.self, from: data)
        path = snapshot.path
        presentedSheet = snapshot.presentedSheet
        presentedFullScreen = snapshot.presentedFullScreen
    }
}

// MARK: - Deep Link Resolver

/// Maps URLs to route stacks for deep linking support.
public struct DeepLinkResolver<R: Route> {
    public typealias Handler = (URL) -> [R]?
    private let handlers: [Handler]

    public init(handlers: [Handler]) {
        self.handlers = handlers
    }

    public func resolve(_ url: URL) -> [R]? {
        for handler in handlers {
            if let routes = handler(url) {
                return routes
            }
        }
        return nil
    }
}

// MARK: - Navigation Snapshot

private struct NavigationSnapshot<R: Route>: Codable {
    let path: [R]
    let presentedSheet: R?
    let presentedFullScreen: R?
}
