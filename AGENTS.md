# Agent Rules: LiftVolt

## Task Completion Rules

### Rule 1: Build Verification Requirement
When working on implementation tasks (as defined in `specs/*/tasks.md`), an agent **MUST NOT** mark any task as completed (`[X]`) until **BOTH** of the following build verifications pass:

1. **iOS Target Build**: The main iOS app target must compile successfully
2. **watchOS Target Build**: The Apple Watch app target must compile successfully

**Implementation:**
- After completing any implementation work for a task, the agent must verify both builds using available build tools (e.g., XcodeMCP, xcodebuild)
- Only when both targets build without errors may the task be marked as `[X]` in the tasks file
- If either build fails, the agent must fix the issues before marking the task complete
- The agent should report build status clearly in their response

**Exceptions:**
- Documentation-only tasks (e.g., creating `.md` files in `docs/`)
- Planning tasks that don't involve code changes
- Tasks explicitly marked as "documentation" or "manual validation"

**Enforcement:**
This rule applies to all implementation tasks including but not limited to:
- Model implementations (`T007-T010`)
- Service implementations (`T011-T015`)
- UI implementations (`T016-T025`)
- Integration tasks (`T026-T030`)

### Rule 2: Latest Platform Versions Requirement
When implementing code for iOS and watchOS, an agent **MUST** use the latest available platform versions and their corresponding APIs, frameworks, and best practices.

**Current Target Versions:**
- **iOS 26.0+** (latest available)
- **watchOS 26.0+** (latest available)
- **Swift 6** with latest language features

**Implementation:**
- Use the newest APIs and frameworks (e.g., `@Observable` instead of `ObservableObject`)
- Import required modern frameworks (e.g., `import Observation`)
- **MANDATORY: Use watchOS 26 Liquid Glass APIs**: `.glassEffect()`, `GlassEffectContainer`, `.buttonStyle(.glass)`, `.glassEffectID()`, `.glassEffectUnion()`
- **MANDATORY: Use watchOS 26 Toolbar APIs**: `.toolbar { }` with `ToolbarItem`, `ToolbarItemGroup`, `.sharedBackgroundVisibility()`
- **MANDATORY: Use WorkoutKit for workout scheduling**: `import WorkoutKit`, `WorkoutScheduler.requestAuthorization()` instead of deprecated `com.apple.developer.healthkit.schedule-auth` entitlement
- Configure Info.plist files with latest feature flags (e.g., `UIObservationTrackingEnabled`, `NSObservationTrackingEnabled`)
- Apply current concurrency patterns (`@MainActor`, `nonisolated`, `Task { @MainActor in ... }`)
- When in doubt about API versions, use Context7 MCP to retrieve the latest documentation

**Rationale:**
This ensures implementations leverage the most current, performant, and Apple-recommended approaches, including the modern watchOS 26 Liquid Glass and Toolbar APIs, preventing technical debt and compatibility issues.

### Rule 3: SwiftUI Best Practices and Architecture Requirements
When implementing code for iOS and watchOS, an agent **MUST** follow SwiftUI best practices and use industry-leading architecture concepts.

**SwiftUI Best Practices:**
- Use proper state management with `@State`, `@Binding`, `@ObservedObject`, `@StateObject`, `@EnvironmentObject`
- Implement view composition and reusability
- Follow single responsibility principle for Views
- Use proper navigation patterns (`NavigationStack`, `NavigationSplitView`)
- Implement accessibility support (`accessibilityLabel`, `accessibilityValue`, etc.)
- Use proper animation and transition patterns

**Architecture Requirements:**
- Implement MVVM (Model-View-ViewModel) pattern
- Use dependency injection for services
- Separate business logic from UI logic
- Implement proper error handling and loading states
- Use Combine or async/await for reactive programming
- Follow Clean Architecture principles
- Implement proper data flow patterns

**Platform-Specific Development:**
- **NO SHARED FILES**: All files (UI, business logic, models, services) must be platform-specific and located in their respective target directories
- iOS files belong exclusively in the `LiftVolt/` target directory
- watchOS files belong exclusively in the `LiftVolt (Watch) Watch App/` target directory
- Code duplication between platforms is accepted and preferred for build stability and maintainability
- **iOS Human Interface Guidelines (HIG) compliance is mandatory** for all iOS UI implementations
- **watchOS Human Interface Guidelines compliance is mandatory** for all watchOS UI implementations
- **MANDATORY: Use watchOS 26 Liquid Glass in watchOS apps**: All buttons should use `.buttonStyle(.glass)`, prominent UI elements should use `.glassEffect()`, containers should use `GlassEffectContainer`
- **MANDATORY: Use watchOS 26 Toolbar patterns**: All navigation should use `.toolbar { }` with appropriate `ToolbarItem` placements
- Design watchOS interfaces following watchOS HIG: compact layouts, Digital Crown navigation, Haptic Feedback, appropriate button sizes, Liquid Glass materials
- Design iOS interfaces following iOS HIG: Touch-optimized controls, gesture recognition, large screen utilization
- Data synchronization between platforms occurs via WatchConnectivity APIs and App Groups

**Code Quality:**
- Write testable, maintainable code
- Use protocol-oriented programming where appropriate
- Implement proper logging and debugging support
- **Strict adherence to iOS and watchOS Human Interface Guidelines** for platform-appropriate user experiences
- Ensure performance optimization for both platforms

**Rationale:**
This ensures the codebase follows industry standards, is maintainable, scalable, and provides the best user experience on both iOS and watchOS platforms. Platform-specific development without shared modules eliminates build complexity, simplifies dependency management, and aligns with Apple's design philosophy. Code duplication is an acceptable trade-off for build stability and platform-optimized implementations.

---

*This file defines binding rules for agents working on the LiftVolt project. All agents must follow these rules without exception.*
