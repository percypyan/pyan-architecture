# Module Composition

Embed a child module inside a parent module.

## Overview

A ``ModuleBuilder`` conforms to `View`, so a child module can be returned
directly from the parent's `build(screen:with:)` method. The parent
passes a dismiss callback wired to its own router so the child can
dismiss itself without knowing about the parent's navigation.

### Example

Give the child builder an `onDismiss` closure:

```swift
struct SettingsBuilder: ModuleBuilder {
    let container: Container
    let onDismiss: () -> Void

    var root: some View { root(for: .general) }

    func build(screen: SettingsScreen, with router: any AssociatedRouter) -> any View {
        // ...
    }
}
```

Then return it from the parent builder, binding dismiss to the parent's
router:

```swift
func build(screen: ParentScreen, with router: any AssociatedRouter) -> any View {
    switch screen {
    case .settings:
        SettingsBuilder(container: container, onDismiss: { router.dismissScreen() })
    case .home:
        HomeScreen(presenter: .init(router: router))
    }
}
```

The dismiss callback is the only connection point between the two modules.

### Push or Present the Child

The segue of the child's screen key decides how the child is shown. Here
`.settings` has no segue, so it is pushed:

- **Pushed** -- the child joins the parent's `NavigationStack`: its screens
  push onto the same stack, and the back button walks through both modules.
  The child's router dismisses only the child's screens. At the child's root,
  its `dismissScreen()` removes the child, like the back button; its
  `dismissAll()` returns to the child's root. The parent's `dismissScreen()`,
  which `onDismiss` calls, removes the child with every screen it pushed.
- **Sheet or full-screen cover** -- the child gets its own `NavigationStack`
  inside the presentation, and `onDismiss` closes the presentation.

### Separate Dependencies

If the child needs services the parent does not provide, give it its own
container. A ``Container`` has no parent, so forward the services the child
shares with the parent by resolving them from the parent container:

```swift
case .settings:
    SettingsBuilder(
        container: Container()
            .register(ProfileService.self) { _ in <~container }
            .register(SettingsService.self) { _ in DefaultSettingsService() },
        onDismiss: { router.dismissScreen() }
    )
```

