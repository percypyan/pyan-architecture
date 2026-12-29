//
//  LoggingManager+MockStorage.swift
//  PyanArchitectureTestSupport
//
//  Created by Perceval Archimbaud on 29/12/2026.
//

import PyanArchitecture

public extension LoggingManager {
	/// Creates a logging manager that records every log into the given storage.
	///
	/// This manager never bootstraps swift-log's `LoggingSystem`, so tests can create as many as
	/// they need.
	///
	/// - Parameter storage: The storage to read the logged records from.
	convenience init(withMockStorage storage: MockLogHandler.Storage) {
		self.init(handlerFactory: { label, metadataProvider in
			var handler = MockLogHandler(label: label, storage: storage)
			handler.metadataProvider = metadataProvider
			return handler
		})
	}
}
