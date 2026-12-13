//
//  LoggingManager.swift
//  pyan-architecture
//
//  Created by Perceval Archimbaud on 02/03/2026.
//

import Foundation
import Synchronization

/// Manages the logging system bootstrap and provides categorized loggers.
///
/// `LoggingManager` wraps PyanLogging's ``LoggerFactory`` and
/// ``MetadataContainer`` into a single entry point. Call ``bootstrap(_:)`` early
/// in your app's lifecycle to configure the log handler; if you call
/// ``logger(for:)`` before bootstrapping, a default `OSLogHandler` is used
/// automatically.
///
/// swift-log's `LoggingSystem` is process-wide: the first manager to bootstrap,
/// explicitly or automatically, installs its handler and its ``metadataContainer``.
/// Later bootstraps, from any manager, are ignored with a warning.
///
/// ```swift
/// enum AppLogCategory: String, LogCategory { case network, ui }
/// enum AppMetadata: String, MetadataKey { case userId }
///
/// let logging = LoggingManager<AppLogCategory, AppMetadata>()
///     .bootstrap { label, provider in
///         OSLogHandler(label: label, category: "App", metadataProvider: provider)
///     }
///
/// let logger = logging.logger(for: .network)
/// ```
public final class LoggingManager<Category: LogCategory, AppMetadataKey: MetadataKey>: Sendable {
	/// A convenience alias for the metadata container parameterized with the app's metadata key type.
	public typealias MetadataContainer = PyanLogging.MetadataContainer<AppMetadataKey>

	private let id = UUID()
	private let bootstrapper: LoggingSystemBootstrapper
	private let factory: LoggerFactory<Category>

	/// The metadata container used to attach global metadata to every log message.
	public let metadataContainer: MetadataContainer = .init()

	private static var label: String { Bundle.main.bundleIdentifier ?? "PyanLogger" }

	/// Creates a new logging manager.
	public convenience init() {
		self.init(bootstrapper: .shared)
	}

	init(bootstrapper: LoggingSystemBootstrapper) {
		self.bootstrapper = bootstrapper
		self.factory = .init(label: Self.label)
	}

	#if DEBUG
	/// Creates a logging manager pre-configured with a mock log handler for testing.
	///
	/// This manager never bootstraps swift-log's `LoggingSystem`: it routes all log
	/// output to a ``MockLogHandler`` backed by the provided storage, making it
	/// easy to assert on logged messages in unit tests.
	///
	/// - Parameter storage: The backing storage that captures log entries
	///   produced by the mock handler.
	///
	///  > important: This initializer is only available in **Debug** builds.
	public init(withMockStorage storage: MockLogHandler.Storage) {
		self.bootstrapper = LoggingSystemBootstrapper { _, _ in }
		self.factory = .init(label: Self.label) { label, provider in
			MockLogHandler(label: label, storage: storage)
		}
	}
	#endif

	/// Returns a logger for the given category.
	///
	/// Bootstraps the logging system with a default `OSLogHandler` if no manager has bootstrapped it yet.
	///
	/// - Parameter category: The log category to use.
	/// - Returns: A configured `Logger` instance.
	public func logger(for category: Category) -> Logger {
		_ = bootstrapper.bootstrapIfNeeded(
			.init(owner: id, isAutomatic: true),
			factory: { label, provider in
				OSLogHandler(label: label, category: "Uncategorized", metadataProvider: provider)
			},
			metadataProvider: metadataContainer.provider
		)

		return factory.logger(for: category)
	}

	/// Bootstraps the logging system with the given log handler factory.
	///
	/// - Parameter factory: A closure that creates a log handler for the given label and metadata provider.
	/// - Returns: The logging manager instance for method chaining.
	@discardableResult
	public func bootstrap(
		_ factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler
	) -> Self {
		return bootstrap(factory, metadataProvider: nil)
	}

	/// Bootstraps the logging system with the given log handler factory and a custom metadata provider.
	///
	/// The ``metadataContainer``'s provider is automatically multiplexed with
	/// the supplied `metadataProvider`, taking precedence.
	///
	/// If the logging system is already bootstrapped, the call is ignored with a warning. Bootstrapping
	/// the same manager twice, or after its own ``logger(for:)`` bootstrapped it, also fails an assertion.
	///
	/// - Parameters:
	///   - factory: A closure that creates a log handler for the given label and metadata provider.
	///   - metadataProvider: An additional metadata provider to merge.
	/// - Returns: The logging manager instance for method chaining.
	@discardableResult
	public func bootstrap(
		_ factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler,
		metadataProvider: Logger.MetadataProvider?
	) -> Self {
		let provider: Logger.MetadataProvider?
		if let metadataProvider {
			provider = .multiplex([
				metadataProvider,
				metadataContainer.provider // Takes precedence
			])
		} else {
			provider = metadataContainer.provider
		}

		let request = LoggingSystemBootstrapper.Bootstrap(owner: id, isAutomatic: false)
		guard let existing = bootstrapper.bootstrapIfNeeded(request, factory: factory, metadataProvider: provider) else {
			return self
		}

		let message: Logger.Message = existing.isAutomatic
			? "LoggingSystem was already bootstrapped by a call to `logger(for:)`. Ignoring."
			: "LoggingSystem was already bootstrapped. Ignoring."
		if existing.owner == request.owner {
			assertionFailure("\(message)")
		}
		Logger(label: Self.label).warning(message)
		return self
	}

	@available(*, deprecated, renamed: "bootstrap(_:)")
	@discardableResult
	public func boostrap(
		_ factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler
	) -> Self {
		return bootstrap(factory)
	}

	@available(*, deprecated, renamed: "bootstrap(_:metadataProvider:)")
	@discardableResult
	public func boostrap(
		_ factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler,
		metadataProvider: Logger.MetadataProvider?
	) -> Self {
		return bootstrap(factory, metadataProvider: metadataProvider)
	}
}

/// Records whether swift-log's process-wide `LoggingSystem` has been bootstrapped, and by whom.
final class LoggingSystemBootstrapper: Sendable {
	struct Bootstrap: Sendable {
		let owner: UUID
		let isAutomatic: Bool
	}

	typealias SystemBootstrap = @Sendable (
		_ factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler,
		_ metadataProvider: Logger.MetadataProvider?
	) -> Void

	static let shared = LoggingSystemBootstrapper { factory, metadataProvider in
		LoggingSystem.bootstrap(factory, metadataProvider: metadataProvider)
	}

	private let systemBootstrap: SystemBootstrap
	private let current = Mutex<Bootstrap?>(nil)

	init(systemBootstrap: @escaping SystemBootstrap) {
		self.systemBootstrap = systemBootstrap
	}

	/// Bootstraps the system if nothing has yet.
	///
	/// - Returns: `nil` if this call bootstrapped the system, otherwise the bootstrap already in place.
	func bootstrapIfNeeded(
		_ request: Bootstrap,
		factory: @Sendable @escaping (String, Logger.MetadataProvider?) -> any LogHandler,
		metadataProvider: Logger.MetadataProvider?
	) -> Bootstrap? {
		current.withLock { current in
			if let current { return current }
			systemBootstrap(factory, metadataProvider)
			current = request
			return nil
		}
	}
}
