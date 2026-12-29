# ``PyanArchitectureTestSupport``

Test doubles for modules built with PyanArchitecture.

## Overview

This module re-exports PyanRouterTestSupport and PyanLoggingTestSupport, which
provide `MockRouter` and `MockLogHandler`, and connects them to PyanArchitecture.

Add the `PyanArchitectureTestSupport` product to your test targets only, so it
never reaches your app:

```swift
.testTarget(
    name: "MyAppTests",
    dependencies: [
        .product(name: "PyanArchitectureTestSupport", package: "pyan-architecture")
    ]
)
```

### Assert navigation

Every presenter gives access to the mock router of its module:

```swift
let router = HomePresenter.MockRouter()
let presenter = HomePresenter(router: router, service: MockProfileService())

presenter.goToDetail()

#expect(router.hasNavigated(to: .detail(id: "42")))
```

### Assert logs

Create a `LoggingManager` with a storage, then read its records:

```swift
let storage = MockLogHandler.Storage()
let logging = LoggingManager<AppLogCategory, AppMetadata>(withMockStorage: storage)

logging.logger(for: .network).info("Request sent")

#expect(storage.records.map(\.event.message) == ["Request sent"])
```
