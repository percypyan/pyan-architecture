//
//  TestFixtures.swift
//  PyanArchitectureTests
//
//  Created by Claude on 07/03/2026.
//

import SwiftUI
@testable import PyanArchitecture

// MARK: - Test Screen & Modal

enum TestScreen: BuildableScreen {
	case home
	case detail
	case sheetScreen

	var segue: Segue {
		switch self {
		case .sheetScreen: .sheet
		default: .push
		}
	}
}

enum TestModal: BuildableModal {
	case confirmation
}

// MARK: - Test Builder

@MainActor
struct TestBuilder: ModuleBuilder {
	let container: Container

	var root: some View {
		root(for: .home)
	}

	func build(screen: TestScreen, with router: any AssociatedRouter) -> any View {
		Text(verbatim: "Screen: \(screen)")
	}

	func build(modal: TestModal) -> any Modal {
		TestModalView()
	}
}

struct TestModalView: Modal {
	let transition: AnyTransition = .opacity
	let animation: Animation = .default

	var content: some View {
		Text("Modal")
	}
}

// MARK: - Sub Module Builder

@MainActor
struct SubTestBuilder: ModuleBuilder {
	let container: Container
	let onDismiss: () -> Void

	var root: some View {
		root(for: .home)
	}

	func build(screen: TestScreen, with router: any AssociatedRouter) -> any View {
		Text("SubModule")
	}

	func build(modal: TestModal) -> any Modal {
		TestModalView()
	}
}

// MARK: - Screen Conformance

// Compiles only if `@Presenter` emits a conformance that a plain `Screen` conformance can use.
@Observable
@Presenter
final class ConformanceCheckPresenter {
	let router: any TestBuilder.AssociatedRouter

	init(router: any TestBuilder.AssociatedRouter) {
		self.router = router
	}
}

struct ConformanceCheckScreen: Screen {
	@State var presenter: ConformanceCheckPresenter

	var screenBody: some View {
		Text("Conformance check")
	}
}
