//
//  LoggingManagerTests.swift
//  PyanArchitectureTests
//
//  Created by Perceval Archimbaud on 13/12/2026.
//

import Testing
import Synchronization
import PyanArchitectureTestSupport
@testable import PyanArchitecture

private enum TestLogCategory: String, LogCategory {
	case general
}

private enum TestMetadataKey: String, MetadataKey {
	case userID
}

private final class SystemBootstrapSpy: Sendable {
	private let factories = Mutex<[@Sendable (String, Logger.MetadataProvider?) -> any LogHandler]>([])

	var count: Int { factories.withLock { $0.count } }

	func installedHandler() -> (any LogHandler)? {
		factories.withLock { $0.first }?("label", nil)
	}

	func makeBootstrapper() -> LoggingSystemBootstrapper {
		LoggingSystemBootstrapper { factory, _ in
			self.factories.withLock { $0.append(factory) }
		}
	}
}

@Suite("LoggingManager")
struct LoggingManagerTests {
	private typealias Manager = LoggingManager<TestLogCategory, TestMetadataKey>

	@Test("Repeated logger(for:) calls bootstrap the logging system once")
	func automaticBootstrapRunsOnce() {
		let spy = SystemBootstrapSpy()
		let manager = Manager(bootstrapper: spy.makeBootstrapper())

		_ = manager.logger(for: .general)
		_ = manager.logger(for: .general)

		#expect(spy.count == 1)
	}

	@Test("A second manager's bootstrap is ignored")
	func firstBootstrapWins() {
		let spy = SystemBootstrapSpy()
		let bootstrapper = spy.makeBootstrapper()

		Manager(bootstrapper: bootstrapper).bootstrap { _, _ in SwiftLogNoOpLogHandler() }
		Manager(bootstrapper: bootstrapper).bootstrap { label, _ in StreamLogHandler.standardOutput(label: label) }

		#expect(spy.count == 1)
		#expect(spy.installedHandler() is SwiftLogNoOpLogHandler)
	}

	@Test("A manager with a mock storage records its logs there")
	func mockStorageRecordsLogs() {
		let storage = MockLogHandler.Storage()
		let manager = Manager(withMockStorage: storage)

		manager.logger(for: .general).info("Request sent")

		#expect(storage.records.map(\.event.message) == ["Request sent"])
	}

	@Test("A manager with a mock storage records its global metadata")
	func mockStorageRecordsGlobalMetadata() {
		let storage = MockLogHandler.Storage()
		let manager = Manager(withMockStorage: storage)
		manager.metadataContainer.update(.userID, value: "42")

		manager.logger(for: .general).info("Request sent")

		#expect(storage.records.map { $0.finalMetadata[TestMetadataKey.userID.key] } == ["42"])
	}
}
