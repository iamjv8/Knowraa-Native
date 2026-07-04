# Knowraa Desktop — Native macOS Application
## AI Agent Spec · SwiftUI Edition (Xcode / Cursor Ready)

> **Status:** Ready for implementation
> **Product:** Knowraa Desktop — "Your documents. Your intelligence. Your machine."
> **Platform:** macOS 13.0+ (Apple Silicon primary, Intel Mac fallback)
> **Architecture:** SwiftUI + Swift + Python FastAPI sidecar
> **Core Principle:** 100% offline after model download · No cloud · No telemetry

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Brand Identity & Design System](#2-brand-identity--design-system)
   - 2.1 [Color Tokens — Swift](#21-color-tokens--swift)
   - 2.2 [Typography](#22-typography)
   - 2.3 [Spacing & Radius](#23-spacing--radius)
   - 2.4 [Motion & Animation](#24-motion--animation)
   - 2.5 [SwiftUI Design Patterns](#25-swiftui-design-patterns)
3. [Repository Structure](#3-repository-structure)
4. [Tech Stack & Dependencies](#4-tech-stack--dependencies)
5. [Architecture Overview](#5-architecture-overview)
6. [Swift App Layer](#6-swift-app-layer)
   - 6.1 [App Entry Point](#61-app-entry-point)
   - 6.2 [Sidecar Manager](#62-sidecar-manager)
   - 6.3 [API Client](#63-api-client)
   - 6.4 [SSE Streaming](#64-sse-streaming)
   - 6.5 [State Management (@Observable)](#65-state-management-observable)
7. [SwiftUI Views](#7-swiftui-views)
   - 7.1 [Root Layout — NavigationSplitView](#71-root-layout--navigationsplitview)
   - 7.2 [Sidebar](#72-sidebar)
   - 7.3 [Chat View](#73-chat-view)
   - 7.4 [Documents View](#74-documents-view)
   - 7.5 [Settings View](#75-settings-view)
   - 7.6 [Source Panel](#76-source-panel)
   - 7.7 [Onboarding Sheet](#77-onboarding-sheet)
   - 7.8 [Brand Components](#78-brand-components)
   - 7.9 [Reusable UI Components](#79-reusable-ui-components)
8. [Python FastAPI Sidecar](#8-python-fastapi-sidecar)
   - 8.1 [Startup & Runtime Detection](#81-startup--runtime-detection)
   - 8.2 [Document Ingestion Pipeline](#82-document-ingestion-pipeline)
   - 8.3 [Embedding Engine](#83-embedding-engine)
   - 8.4 [Vector Store (ChromaDB)](#84-vector-store-chromadb)
   - 8.5 [Retrieval & Prompt Builder](#85-retrieval--prompt-builder)
   - 8.6 [LLM Inference (MLX)](#86-llm-inference-mlx)
   - 8.7 [API Endpoints](#87-api-endpoints)
9. [Data Models — Swift](#9-data-models--swift)
10. [macOS Native Features](#10-macos-native-features)
11. [Data Layer — Python](#11-data-layer--python)
12. [Model Management](#12-model-management)
13. [RAG Pipeline — End to End](#13-rag-pipeline--end-to-end)
14. [Xcode Project Configuration](#14-xcode-project-configuration)
15. [Error Handling & Edge Cases](#15-error-handling--edge-cases)
16. [Implementation Phases](#16-implementation-phases)
17. [Conventions & Rules](#17-conventions--rules)

---

## 1. Project Overview

**Knowraa Desktop** is a native macOS application for local RAG (Retrieval-Augmented Generation). Users upload documents (PDF, DOCX, TXT, MD), ask questions in natural language, and receive answers grounded in their own files — generated entirely on-device using Apple Silicon MLX inference. No data leaves the machine.

The product name **Knowraa** is spelled exactly as written — double-A — in all UI copy, window titles, bundle identifiers, and documentation. Never "KnowrAA", "knowraa", or "KNOWRAA" in body copy.

### Why Native SwiftUI over Tauri
- No WebView overhead — 40–80 MB RAM vs 150–250 MB
- Core Animation rendering — buttery 120fps on ProMotion displays
- Full macOS API surface: Spotlight, Quick Look, Keychain, Notifications, drag & drop
- `.dmg` feels like a real Mac app, not an Electron wrapper
- Automatic Dark/Light mode, VoiceOver, Dynamic Type — zero extra work

### Architecture in one line
```
SwiftUI (views) → @Observable stores (state) → APIClient (URLSession) → Python FastAPI sidecar (MLX + ChromaDB)
```

---

## 2. Brand Identity & Design System

Knowraa Desktop is a native sibling of the Knowraa SaaS product. The visual language carries over: **deep navy surfaces, teal-to-blue gradient mark, Plus Jakarta Sans wordmark**. On macOS, this is expressed through SwiftUI's `Color` and `Font` APIs rather than CSS, but the identity is identical.

**Signature element:** The animated K mark in the sidebar — slow gradient glow breathe at idle (4s), fast teal pulse during LLM generation (0.8s). This is the one bold moment. Everything else is still and precise.

### 2.1 Color Tokens — Swift

**File:** `KnowraaDesktop/Resources/Colors.xcassets` + `KnowraaDesktop/Theme/KnowraaColors.swift`

Define all colors in the Asset Catalog (for Dark/Light automatic support) and expose via a Swift namespace.

```swift
// KnowraaColors.swift
import SwiftUI

extension Color {
    // SURFACES — layered depth system
    static let knowraaBase      = Color("KnowraaBase")      // #0A0E1A — root background
    static let knowraaSurface   = Color("KnowraaSurface")   // #0F1421 — main content area
    static let knowraaCard      = Color("KnowraaCard")      // #161D2E — cards, panels, inputs
    static let knowraaElevated  = Color("KnowraaElevated")  // #1C2438 — dropdowns, popovers
    static let knowraaBorder    = Color("KnowraaBorder")    // #1E2A40 — dividers
    static let knowraaBorderBright = Color("KnowraaBorderBright") // #2A3A55 — focused borders

    // BRAND GRADIENT
    static let knowraaTeal      = Color("KnowraaTeal")      // #1E9B87 — primary accent
    static let knowraaTealDim   = Color("KnowraaTealDim")   // #1E9B87 @ 15% opacity
    static let knowraaTealGlow  = Color("KnowraaTealGlow")  // #1E9B87 @ 25% opacity
    static let knowraaBlue      = Color("KnowraaBlue")      // #2D5FB4 — secondary brand

    // TEXT HIERARCHY
    static let textPrimary      = Color("TextPrimary")      // #F0F4FF
    static let textSecondary    = Color("TextSecondary")    // #8A96B0
    static let textMuted        = Color("TextMuted")        // #4A5568
    static let textInverse      = Color("TextInverse")      // #0A0E1A

    // STATUS
    static let statusSuccess    = Color("StatusSuccess")    // #1E9B87 (reuse teal)
    static let statusWarning    = Color("StatusWarning")    // #F59E0B
    static let statusError      = Color("StatusError")      // #EF4444
    static let statusIndexing   = Color("StatusIndexing")   // #2D5FB4 (reuse blue)
}

// Gradient shorthand
extension LinearGradient {
    static let knowraaGradient = LinearGradient(
        colors: [.knowraaTeal, .knowraaBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
```

**Asset Catalog entries (Colors.xcassets):**
Each color needs two appearances — Any (Light) and Dark. Since Knowraa is a dark-by-default app, both appearances use the same dark values. Create entries for all 16 colors above.

### 2.2 Typography

macOS system fonts are used for accessibility and performance. Custom font (`Plus Jakarta Sans`) is used for the Knowraa wordmark and screen titles only — loaded as a bundled resource.

```swift
// KnowraaFonts.swift
import SwiftUI

extension Font {
    // Display — Plus Jakarta Sans (bundled)
    static let knowraaDisplayLg = Font.custom("PlusJakartaSans-Bold",   size: 26)
    static let knowraaDisplaySm = Font.custom("PlusJakartaSans-SemiBold", size: 18)

    // Body — SF Pro (system) for legibility on macOS
    static let knowraaBodyLg   = Font.system(size: 14, weight: .regular)
    static let knowraaBodyMd   = Font.system(size: 13, weight: .regular)
    static let knowraaBodySm   = Font.system(size: 11, weight: .regular)

    // Mono — SF Mono for file paths, token counts, chunk IDs
    static let knowraaMonoSm   = Font.system(size: 11, weight: .regular, design: .monospaced)

    // Label — uppercase small caps for nav
    static let knowraaLabel    = Font.system(size: 10, weight: .medium)
}
```

**Font file:** Bundle `PlusJakartaSans-Bold.ttf` and `PlusJakartaSans-SemiBold.ttf` in `KnowraaDesktop/Resources/Fonts/`. Register in `Info.plist` under `ATSApplicationFontsPath` or `UIAppFonts`.

### 2.3 Spacing & Radius

```swift
// KnowraaSpacing.swift
enum KnowraaSpacing {
    static let xs:  CGFloat = 4
    static let sm:  CGFloat = 8
    static let md:  CGFloat = 12
    static let lg:  CGFloat = 16
    static let xl:  CGFloat = 20
    static let xxl: CGFloat = 24
    static let xxxl: CGFloat = 32
}

enum KnowraaRadius {
    static let sm:   CGFloat = 6
    static let md:   CGFloat = 10
    static let lg:   CGFloat = 14
    static let xl:   CGFloat = 20
    static let full: CGFloat = 9999
}
```

### 2.4 Motion & Animation

SwiftUI animations replace CSS keyframes. Core Animation handles all rendering.

```swift
// KnowraaAnimations.swift
import SwiftUI

extension Animation {
    // Standard transitions
    static let knowraaFade     = Animation.easeOut(duration: 0.15)
    static let knowraaSlide    = Animation.easeOut(duration: 0.2)
    static let knowraaSpring   = Animation.spring(response: 0.35, dampingFraction: 0.75)

    // K logo animations
    static let knowraaBreathe  = Animation.easeInOut(duration: 4).repeatForever(autoreverses: true)
    static let knowraaPulse    = Animation.easeInOut(duration: 0.8).repeatForever(autoreverses: true)
}

// KLogoState drives the animated K mark
enum KLogoState {
    case idle       // slow breathe, 40% glow
    case generating // fast pulse, 100% glow
}
```

**Signature animation — K logo glow:**
```swift
// In KnowraaLogoView
@State private var glowIntensity: CGFloat = 0.4

var body: some View {
    KMarkShape()                                    // custom Shape drawing the K path
        .fill(LinearGradient.knowraaGradient)
        .shadow(color: .knowraaTeal.opacity(glowIntensity), radius: glowIntensity * 20)
        .onAppear {
            withAnimation(isGenerating
                ? .knowraaPulse
                : .knowraaBreathe
            ) {
                glowIntensity = isGenerating ? 1.0 : 0.8
            }
        }
        .onChange(of: isGenerating) { _, generating in
            withAnimation(generating ? .knowraaPulse : .knowraaBreathe) {
                glowIntensity = generating ? 1.0 : 0.4
            }
        }
}
```

**View transitions:**
```swift
// Slide in from trailing (source panel)
.transition(.move(edge: .trailing).combined(with: .opacity))

// Fade + small Y offset (messages appearing)
.transition(.asymmetric(
    insertion: .opacity.combined(with: .offset(y: 6)),
    removal: .opacity
))

// Sheet / onboarding
.sheet(isPresented: $showOnboarding) { OnboardingView() }
```

### 2.5 SwiftUI Design Patterns

**Always use these patterns. Never deviate.**

```swift
// ─── Background layering ─────────────────────────────────────────
// Root window: .knowraaBase
// Content panels: .knowraaSurface
// Cards / inputs: .knowraaCard
// Popovers / menus: .knowraaElevated

// ─── Modifiers shorthand (use ViewModifiers, not inline) ─────────
struct KnowraaCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.knowraaCard)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.lg)
                    .stroke(Color.knowraaBorder, lineWidth: 1)
            )
    }
}

struct KnowraaSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.knowraaSurface)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md))
    }
}

extension View {
    func knowraaCard()    -> some View { modifier(KnowraaCard()) }
    func knowraaSurface() -> some View { modifier(KnowraaSurface()) }
}

// ─── Accessibility ───────────────────────────────────────────────
// Always add .accessibilityLabel() to icon-only buttons
// Respect @Environment(\.accessibilityReduceMotion) in all animations
// Never remove focus ring — use .focused() + custom styling instead
```

---

## 3. Repository Structure

```
KnowraaDesktop/
├── KnowraaDesktop.xcodeproj/
│   └── project.pbxproj
│
├── KnowraaDesktop/                        # Swift app target
│   ├── App/
│   │   ├── KnowraaDesktopApp.swift        # @main entry point
│   │   ├── AppDelegate.swift              # NSApplicationDelegate hooks
│   │   └── WindowManager.swift            # Window configuration
│   │
│   ├── Theme/
│   │   ├── KnowraaColors.swift            # Color namespace extensions
│   │   ├── KnowraaFonts.swift             # Font namespace extensions
│   │   ├── KnowraaSpacing.swift           # Spacing + radius constants
│   │   ├── KnowraaAnimations.swift        # Animation presets
│   │   └── ViewModifiers.swift            # .knowraaCard(), .knowraaSurface()
│   │
│   ├── Views/
│   │   ├── Root/
│   │   │   ├── RootView.swift             # NavigationSplitView shell
│   │   │   └── SidebarView.swift          # Icon navigation sidebar
│   │   ├── Chat/
│   │   │   ├── ChatView.swift             # Main chat screen
│   │   │   ├── MessageBubbleView.swift    # User + assistant bubbles
│   │   │   ├── ChatInputView.swift        # Auto-grow text field + send
│   │   │   ├── StreamingCursorView.swift  # Blinking teal block cursor
│   │   │   ├── CitationBadgeView.swift    # [N] inline tappable badge
│   │   │   ├── DocFilterView.swift        # Document scope picker
│   │   │   ├── SourcePanelView.swift      # Trailing panel: chunks + scores
│   │   │   ├── SourceCardView.swift       # Individual source chunk card
│   │   │   └── EmptyChatView.swift        # Empty state + suggestion chips
│   │   ├── Documents/
│   │   │   ├── DocumentsView.swift        # Document library screen
│   │   │   ├── DocumentCardView.swift     # Card: name, status, actions
│   │   │   ├── DropZoneView.swift         # Drag-and-drop upload target
│   │   │   ├── IngestionProgressView.swift # Progress bar during indexing
│   │   │   └── EmptyDocumentsView.swift   # Empty state with CTA
│   │   ├── Settings/
│   │   │   ├── SettingsView.swift         # Settings screen
│   │   │   ├── ModelSectionView.swift     # Active model + change
│   │   │   ├── RAGTuningView.swift        # Chunk size, overlap, top-k
│   │   │   └── StorageSectionView.swift   # Paths + reset index
│   │   ├── Onboarding/
│   │   │   ├── OnboardingView.swift       # First-launch model selection
│   │   │   ├── ModelOptionView.swift      # Selectable model card
│   │   │   └── DownloadProgressView.swift # Model download progress
│   │   └── Components/
│   │       ├── Brand/
│   │       │   ├── KnowraaLogoView.swift  # Animated K mark (Shape-based)
│   │       │   └── KMarkShape.swift       # Custom Shape: K letterform path
│   │       └── UI/
│   │           ├── KButton.swift          # primary | secondary | ghost | danger
│   │           ├── KBadge.swift           # Status badges
│   │           ├── KProgressBar.swift     # Thin teal fill bar
│   │           ├── KSlider.swift          # Custom range slider
│   │           ├── KSegmentedControl.swift # Segmented button group
│   │           ├── KToast.swift           # Slide-up notifications
│   │           ├── KSpinner.swift         # Teal ring activity indicator
│   │           ├── KSkeletonView.swift    # Shimmer placeholder
│   │           └── KTooltip.swift         # Hover tooltip for sidebar icons
│   │
│   ├── Stores/                            # @Observable state stores
│   │   ├── AppStore.swift                 # Global: sidecar status, LLM ready
│   │   ├── ChatStore.swift                # Messages, streaming, sources
│   │   ├── DocumentStore.swift            # Doc list, upload, polling
│   │   └── SettingsStore.swift            # All settings, persisted
│   │
│   ├── Services/
│   │   ├── SidecarManager.swift           # Spawn, health-poll, kill sidecar
│   │   ├── APIClient.swift                # All URLSession HTTP calls
│   │   ├── SSEClient.swift                # URLSession bytes SSE parser
│   │   └── IngestionPoller.swift          # Polls /documents/{id}/status
│   │
│   ├── Models/                            # Swift data models (Codable)
│   │   ├── Document.swift
│   │   ├── Message.swift
│   │   ├── Source.swift
│   │   ├── ChatRequest.swift
│   │   ├── SSEEvent.swift
│   │   ├── ModelInfo.swift
│   │   └── AppSettings.swift
│   │
│   ├── Resources/
│   │   ├── Colors.xcassets                # All KnowraaX color assets
│   │   ├── Fonts/
│   │   │   ├── PlusJakartaSans-Bold.ttf
│   │   │   └── PlusJakartaSans-SemiBold.ttf
│   │   └── Assets.xcassets                # App icon, other image assets
│   │
│   └── Info.plist
│
├── sidecar/                               # Python FastAPI backend (UNCHANGED)
│   ├── main.py
│   ├── config.py
│   ├── database.py
│   ├── routers/
│   │   ├── documents.py
│   │   ├── chat.py
│   │   ├── models.py
│   │   └── health.py
│   ├── services/
│   │   ├── ingestion.py
│   │   ├── retrieval.py
│   │   ├── embedding.py
│   │   └── llm/
│   │       ├── __init__.py
│   │       ├── base.py
│   │       ├── mlx_provider.py
│   │       └── llamacpp_provider.py
│   ├── parsers/
│   │   ├── pdf_parser.py
│   │   ├── docx_parser.py
│   │   └── text_parser.py
│   ├── requirements.txt
│   ├── requirements-apple-silicon.txt
│   └── build_sidecar.sh                   # PyInstaller → KnowraaDesktop/Resources/
│
└── README.md
```

---

## 4. Tech Stack & Dependencies

### Swift / macOS
```
Swift 5.9+
SwiftUI (macOS 13+)
Foundation (URLSession, Process, FileManager)
Combine (for legacy compatibility if needed — prefer async/await)
AppKit (NSApplication, NSWorkspace — accessed via SwiftUI interop)

No third-party Swift dependencies. URLSession handles HTTP + SSE natively.
```

### Python Sidecar (identical to Tauri spec)
```
fastapi
uvicorn[standard]
mlx-lm                    # Apple Silicon LLM
mlx-embedders             # Apple Silicon embeddings
llama-cpp-python          # Intel Mac fallback
sentence-transformers     # Intel Mac embeddings fallback
chromadb
pypdf2
python-docx
sqlalchemy
aiosqlite
pydantic / pydantic-settings
python-multipart
sse-starlette
huggingface-hub
```

### Xcode Configuration
```
Xcode 15+
macOS Deployment Target: 13.0
Swift Language Version: 5.9
Bundle Identifier: com.knowraa.desktop
Signing: Apple Developer ID (for distribution)
Entitlements: com.apple.security.network.client (outbound to localhost)
```

---

## 5. Architecture Overview

```
┌──────────────────────────────────────────────────────────────────────┐
│                   Knowraa.app (macOS Native)                          │
│                                                                      │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │                     SwiftUI Layer                              │  │
│  │                                                                │  │
│  │   RootView (NavigationSplitView)                               │  │
│  │   ├── SidebarView          (64pt wide, icon nav)               │  │
│  │   ├── ChatView             (default selected)                  │  │
│  │   │   └── SourcePanelView  (trailing overlay, 300pt)           │  │
│  │   ├── DocumentsView                                            │  │
│  │   └── SettingsView                                             │  │
│  └──────────────────────────┬─────────────────────────────────────┘  │
│                             │                                        │
│  ┌──────────────────────────▼─────────────────────────────────────┐  │
│  │                   @Observable Stores                           │  │
│  │   AppStore · ChatStore · DocumentStore · SettingsStore         │  │
│  └──────────────────────────┬─────────────────────────────────────┘  │
│                             │                                        │
│  ┌──────────────────────────▼─────────────────────────────────────┐  │
│  │                    Service Layer                               │  │
│  │   SidecarManager    APIClient    SSEClient    IngestionPoller  │  │
│  └──────────────────────────┬─────────────────────────────────────┘  │
│                             │ URLSession (localhost:42001)            │
│  ┌──────────────────────────▼─────────────────────────────────────┐  │
│  │              Python FastAPI Sidecar (subprocess)               │  │
│  │                                                                │  │
│  │   Ingestion → Embedding → ChromaDB                             │  │
│  │   Retrieval → Prompt Builder → MLX LLM → SSE stream           │  │
│  │   SQLite (documents, messages, settings)                       │  │
│  └────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────┘

~/.knowraa/
├── chroma_db/        ChromaDB vector store
├── documents/        Original uploaded files (never deleted)
├── models/           MLX model weights from HuggingFace
├── metadata.db       SQLite
└── config.json       User settings
```

---

## 6. Swift App Layer

### 6.1 App Entry Point

**File:** `KnowraaDesktop/App/KnowraaDesktopApp.swift`

```swift
import SwiftUI

@main
struct KnowraaDesktopApp: App {
    @State private var appStore = AppStore()
    @State private var chatStore = ChatStore()
    @State private var documentStore = DocumentStore()
    @State private var settingsStore = SettingsStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appStore)
                .environment(chatStore)
                .environment(documentStore)
                .environment(settingsStore)
                .frame(minWidth: 900, minHeight: 600)
                .background(Color.knowraaBase)
                .preferredColorScheme(.dark)  // Knowraa is dark-first
        }
        .windowStyle(.hiddenTitleBar)       // Custom title bar via SwiftUI
        .windowToolbarStyle(.unified)
        .commands {
            KnowraaCommands()               // Menu bar commands
        }
    }
}
```

**File:** `KnowraaDesktop/App/AppDelegate.swift`

```swift
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillTerminate(_ notification: Notification) {
        // Kill sidecar process before app exits
        SidecarManager.shared.stop()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true  // Quit when window closes (not a menu bar app)
    }
}
```

---

### 6.2 Sidecar Manager

**File:** `KnowraaDesktop/Services/SidecarManager.swift`

```swift
import Foundation

@Observable
final class SidecarManager {
    static let shared = SidecarManager()

    enum Status { case starting, ready, error(String) }

    private(set) var status: Status = .starting
    private var process: Process?
    private let sidecarURL: URL

    init() {
        // Sidecar binary bundled at Contents/MacOS/knowraa-sidecar
        sidecarURL = Bundle.main.url(
            forAuxiliaryExecutable: "knowraa-sidecar"
        )!
    }

    func start() async {
        process = Process()
        process?.executableURL = sidecarURL
        process?.arguments = []

        // Set HOME so sidecar writes to ~/.knowraa/
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = FileManager.default.homeDirectoryForCurrentUser.path
        process?.environment = env

        do {
            try process?.run()
        } catch {
            status = .error("Failed to start sidecar: \(error.localizedDescription)")
            return
        }

        await waitForHealth()
    }

    func stop() {
        process?.terminate()
        process = nil
    }

    private func waitForHealth() async {
        let maxAttempts = 60  // 30 seconds (500ms intervals)
        for _ in 0..<maxAttempts {
            try? await Task.sleep(nanoseconds: 500_000_000)  // 500ms
            if await checkHealth() { return }
        }
        status = .error("Sidecar failed to respond within 30 seconds")
    }

    @discardableResult
    private func checkHealth() async -> Bool {
        guard let url = URL(string: "http://localhost:42001/health") else { return false }
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let health = try? JSONDecoder().decode(HealthResponse.self, from: data) else {
            return false
        }
        if health.status == "ok" {
            status = .ready
            return true
        }
        return false
    }
}
```

---

### 6.3 API Client

**File:** `KnowraaDesktop/Services/APIClient.swift`

```swift
import Foundation

// MARK: — Base URL (single source of truth)
private let baseURL = "http://localhost:42001"

struct APIClient {
    static let shared = APIClient()
    private let session = URLSession.shared
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    // MARK: — Health
    func health() async throws -> HealthResponse {
        try await get("/health")
    }

    // MARK: — Documents
    func listDocuments() async throws -> [KnowraaDocument] {
        try await get("/documents")
    }

    func deleteDocument(_ id: String) async throws {
        try await delete("/documents/\(id)")
    }

    func documentStatus(_ id: String) async throws -> DocumentStatus {
        try await get("/documents/\(id)/status")
    }

    func reindexDocument(_ id: String) async throws {
        try await post("/documents/\(id)/reindex", body: EmptyBody())
    }

    func uploadDocument(fileURL: URL) async throws -> UploadResponse {
        var request = URLRequest(url: URL(string: "\(baseURL)/documents/upload")!)
        request.httpMethod = "POST"

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let fileData = try Data(contentsOf: fileURL)
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, _) = try await session.data(for: request)
        return try decoder.decode(UploadResponse.self, from: data)
    }

    // MARK: — Models
    func listModels() async throws -> [ModelInfo] {
        try await get("/models")
    }

    func loadModel(_ modelId: String) async throws {
        try await post("/models/load", body: ["model_id": modelId])
    }

    func downloadModel(_ modelId: String) async throws {
        try await post("/models/download", body: ["model_id": modelId])
    }

    // MARK: — Settings
    func getSettings() async throws -> AppSettings {
        try await get("/settings")
    }

    func updateSettings(_ settings: AppSettings) async throws {
        try await put("/settings", body: settings)
    }

    // MARK: — Generic helpers
    private func get<T: Decodable>(_ path: String) async throws -> T {
        let (data, _) = try await session.data(from: URL(string: "\(baseURL)\(path)")!)
        return try decoder.decode(T.self, from: data)
    }

    private func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        let (data, _) = try await session.data(for: request)
        return try decoder.decode(T.self, from: data)
    }

    private func post<B: Encodable>(_ path: String, body: B) async throws {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        _ = try await session.data(for: request)
    }

    private func put<B: Encodable>(_ path: String, body: B) async throws {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        _ = try await session.data(for: request)
    }

    private func delete(_ path: String) async throws {
        var request = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        request.httpMethod = "DELETE"
        _ = try await session.data(for: request)
    }
}

struct EmptyBody: Encodable {}
```

---

### 6.4 SSE Streaming

**File:** `KnowraaDesktop/Services/SSEClient.swift`

Native URLSession SSE — no third-party library required.

```swift
import Foundation

struct SSEClient {

    // Returns an AsyncStream of SSEEvent — call from ChatStore.sendMessage()
    func stream(request: ChatRequest) -> AsyncStream<SSEEvent> {
        AsyncStream { continuation in
            Task {
                var urlRequest = URLRequest(url: URL(string: "http://localhost:42001/chat/stream")!)
                urlRequest.httpMethod = "POST"
                urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
                urlRequest.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                urlRequest.httpBody = try? JSONEncoder().encode(request)

                guard let (bytes, _) = try? await URLSession.shared.bytes(for: urlRequest) else {
                    continuation.finish()
                    return
                }

                var eventType = ""
                var dataBuffer = ""

                for try await line in bytes.lines {
                    if line.hasPrefix("event:") {
                        eventType = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                    } else if line.hasPrefix("data:") {
                        dataBuffer = line.dropFirst(5).trimmingCharacters(in: .whitespaces)

                        // Dispatch on complete event+data pair
                        if let event = parseSSEEvent(type: eventType, data: dataBuffer) {
                            continuation.yield(event)
                            if case .done = event { continuation.finish(); return }
                            if case .error = event { continuation.finish(); return }
                        }
                        dataBuffer = ""
                    }
                }
                continuation.finish()
            }
        }
    }

    private func parseSSEEvent(type: String, data: String) -> SSEEvent? {
        guard let jsonData = data.data(using: .utf8) else { return nil }
        let decoder = JSONDecoder()

        switch type {
        case "token":
            guard let payload = try? decoder.decode(TokenPayload.self, from: jsonData) else { return nil }
            return .token(payload.token)
        case "sources":
            guard let payload = try? decoder.decode(SourcesPayload.self, from: jsonData) else { return nil }
            return .sources(payload.sources)
        case "done":
            guard let payload = try? decoder.decode(DonePayload.self, from: jsonData) else { return nil }
            return .done(conversationId: payload.conversation_id, totalTokens: payload.total_tokens)
        case "error":
            guard let payload = try? decoder.decode(ErrorPayload.self, from: jsonData) else { return nil }
            return .error(payload.message)
        default:
            return nil
        }
    }
}

// SSEEvent — all possible events from the stream
enum SSEEvent {
    case token(String)
    case sources([Source])
    case done(conversationId: String, totalTokens: Int)
    case error(String)
}

// Decodable payloads
private struct TokenPayload: Decodable   { let token: String }
private struct SourcesPayload: Decodable { let sources: [Source] }
private struct DonePayload: Decodable    { let conversation_id: String; let total_tokens: Int }
private struct ErrorPayload: Decodable   { let message: String }
```

---

### 6.5 State Management (@Observable)

**File:** `KnowraaDesktop/Stores/ChatStore.swift`

```swift
import SwiftUI
import Observation

@Observable
final class ChatStore {
    // Messages
    var messages: [Message] = []
    var activeConversationId: String? = nil
    var isStreaming: Bool = false

    // Source panel
    var sourcePanelOpen: Bool = false
    var activeSources: [Source] = []

    // Doc filter
    var selectedDocIds: [String] = []  // empty = all docs

    private let sseClient = SSEClient()
    private let api = APIClient.shared

    @MainActor
    func sendMessage(_ query: String) async {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        // Append user message immediately
        let userMessage = Message(
            id: UUID().uuidString,
            role: .user,
            content: query,
            sources: [],
            timestamp: Date(),
            streaming: false
        )
        messages.append(userMessage)

        // Create streaming assistant placeholder
        let assistantId = UUID().uuidString
        var assistantMessage = Message(
            id: assistantId,
            role: .assistant,
            content: "",
            sources: [],
            timestamp: Date(),
            streaming: true
        )
        messages.append(assistantMessage)
        isStreaming = true

        // Stream from SSE
        let request = ChatRequest(
            query: query,
            docIds: selectedDocIds,
            conversationId: activeConversationId,
            maxTokens: 1024,
            temperature: 0.1
        )

        for await event in sseClient.stream(request: request) {
            switch event {
            case .token(let token):
                if let idx = messages.firstIndex(where: { $0.id == assistantId }) {
                    messages[idx].content += token
                }

            case .sources(let sources):
                if let idx = messages.firstIndex(where: { $0.id == assistantId }) {
                    messages[idx].sources = sources
                }

            case .done(let convId, _):
                if let idx = messages.firstIndex(where: { $0.id == assistantId }) {
                    messages[idx].streaming = false
                }
                activeConversationId = convId
                isStreaming = false

            case .error(let msg):
                if let idx = messages.firstIndex(where: { $0.id == assistantId }) {
                    messages[idx].content = "⚠ \(msg)"
                    messages[idx].streaming = false
                }
                isStreaming = false
            }
        }
    }

    func openSourcePanel(sources: [Source]) {
        activeSources = sources
        withAnimation(.knowraaSlide) { sourcePanelOpen = true }
    }

    func closeSourcePanel() {
        withAnimation(.knowraaSlide) { sourcePanelOpen = false }
    }

    func clearConversation() {
        messages = []
        activeConversationId = nil
        sourcePanelOpen = false
    }
}
```

**File:** `KnowraaDesktop/Stores/DocumentStore.swift`

```swift
@Observable
final class DocumentStore {
    var documents: [KnowraaDocument] = []
    var isLoading: Bool = false
    private let api = APIClient.shared

    func loadDocuments() async {
        isLoading = true
        documents = (try? await api.listDocuments()) ?? []
        isLoading = false
    }

    func uploadFile(at url: URL) async {
        guard let response = try? await api.uploadDocument(fileURL: url) else { return }
        // Append optimistic placeholder, poll for status
        let placeholder = KnowraaDocument(
            id: response.docId, filename: response.filename,
            status: .pending, chunkCount: 0,
            fileSize: 0, createdAt: Date()
        )
        documents.append(placeholder)
        await pollStatus(docId: response.docId)
    }

    func deleteDocument(_ id: String) async {
        try? await api.deleteDocument(id)
        documents.removeAll { $0.id == id }
    }

    private func pollStatus(docId: String) async {
        while true {
            try? await Task.sleep(nanoseconds: 1_500_000_000)  // 1.5s
            guard let status = try? await api.documentStatus(docId) else { continue }
            if let idx = documents.firstIndex(where: { $0.id == docId }) {
                documents[idx].status = status.status
                documents[idx].chunkCount = status.chunkCount ?? 0
            }
            if status.status == .indexed || status.status == .error { break }
        }
    }
}
```

**File:** `KnowraaDesktop/Stores/AppStore.swift`

```swift
@Observable
final class AppStore {
    var sidecarStatus: SidecarManager.Status = .starting
    var llmLoaded: Bool = false
    var activeModel: String = ""
    var onboardingRequired: Bool = false
    var showOnboarding: Bool = false
    var chip: String = ""  // "apple_silicon" | "intel_mac"

    func startup() async {
        await SidecarManager.shared.start()
        sidecarStatus = SidecarManager.shared.status
        guard case .ready = sidecarStatus else { return }

        if let health = try? await APIClient.shared.health() {
            llmLoaded = health.llmLoaded
            activeModel = health.model
            chip = health.chip
            onboardingRequired = health.onboardingRequired
            showOnboarding = health.onboardingRequired
        }
    }
}
```

**File:** `KnowraaDesktop/Stores/SettingsStore.swift`

```swift
@Observable
final class SettingsStore {
    var chunkSize: Int = 512
    var chunkOverlap: Int = 64
    var topK: Int = 5
    var maxTokens: Int = 1024
    var temperature: Double = 0.1

    func load() async {
        guard let s = try? await APIClient.shared.getSettings() else { return }
        chunkSize = s.chunkSize
        chunkOverlap = s.chunkOverlap
        topK = s.topK
        maxTokens = s.maxTokens
        temperature = s.temperature
    }

    func save() async {
        let s = AppSettings(chunkSize: chunkSize, chunkOverlap: chunkOverlap,
                            topK: topK, maxTokens: maxTokens, temperature: temperature)
        try? await APIClient.shared.updateSettings(s)
    }
}
```

---

## 7. SwiftUI Views

### 7.1 Root Layout — NavigationSplitView

**File:** `KnowraaDesktop/Views/Root/RootView.swift`

```swift
import SwiftUI

enum NavDestination: Hashable {
    case chat, documents, settings
}

struct RootView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(ChatStore.self) private var chatStore
    @State private var selection: NavDestination = .chat

    var body: some View {
        Group {
            if case .error(let msg) = appStore.sidecarStatus {
                SidecarErrorView(message: msg)
            } else {
                mainContent
            }
        }
        .task { await appStore.startup() }
        .sheet(isPresented: Bindable(appStore).showOnboarding) {
            OnboardingView()
        }
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            SidebarView(selection: $selection)
                .frame(width: 64)
                .background(Color.knowraaBase)

            Divider()
                .background(Color.knowraaBorder)

            ZStack(alignment: .trailing) {
                // Main content area
                Group {
                    switch selection {
                    case .chat:      ChatView()
                    case .documents: DocumentsView()
                    case .settings:  SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.knowraaSurface)

                // Source panel overlay
                if chatStore.sourcePanelOpen {
                    SourcePanelView()
                        .frame(width: 300)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .ignoresSafeArea()
    }
}
```

---

### 7.2 Sidebar

**File:** `KnowraaDesktop/Views/Root/SidebarView.swift`

```swift
import SwiftUI

struct SidebarView: View {
    @Binding var selection: NavDestination
    @Environment(AppStore.self) private var appStore
    @Environment(ChatStore.self) private var chatStore

    var body: some View {
        VStack(spacing: 0) {
            // Draggable title bar region (40pt)
            Color.clear
                .frame(height: 40)
                .contentShape(Rectangle())
                // NSWindow drag handled via WindowGroup .windowStyle(.hiddenTitleBar)

            // K logo
            KnowraaLogoView(isGenerating: chatStore.isStreaming)
                .frame(width: 32, height: 32)
                .padding(.bottom, KnowraaSpacing.lg)

            Divider()
                .background(Color.knowraaBorder)
                .padding(.horizontal, KnowraaSpacing.md)
                .padding(.bottom, KnowraaSpacing.md)

            // Navigation items
            VStack(spacing: KnowraaSpacing.sm) {
                NavItem(icon: "bubble.left.and.bubble.right",
                        label: "Chat",
                        destination: .chat,
                        selection: $selection)

                NavItem(icon: "doc.on.doc",
                        label: "Documents",
                        destination: .documents,
                        selection: $selection)

                NavItem(icon: "gearshape",
                        label: "Settings",
                        destination: .settings,
                        selection: $selection)
            }

            Spacer()

            Divider()
                .background(Color.knowraaBorder)
                .padding(.horizontal, KnowraaSpacing.md)
                .padding(.bottom, KnowraaSpacing.sm)

            // Model status dot
            ModelStatusDot(llmLoaded: appStore.llmLoaded,
                           sidecarStatus: appStore.sidecarStatus)
                .padding(.bottom, KnowraaSpacing.lg)
        }
        .frame(width: 64)
    }
}

struct NavItem: View {
    let icon: String
    let label: String
    let destination: NavDestination
    @Binding var selection: NavDestination

    var isActive: Bool { selection == destination }

    var body: some View {
        Button {
            selection = destination
        } label: {
            Image(systemName: icon)
                .font(.system(size: 18, weight: isActive ? .semibold : .regular))
                .foregroundStyle(isActive ? Color.knowraaTeal : Color.textSecondary)
                .frame(width: 40, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md)
                        .fill(isActive ? Color.knowraaTealGlow : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(label)  // Native macOS tooltip on hover
    }
}

struct ModelStatusDot: View {
    let llmLoaded: Bool
    let sidecarStatus: SidecarManager.Status

    var body: some View {
        Group {
            switch sidecarStatus {
            case .ready where llmLoaded:
                Circle().fill(Color.statusSuccess).frame(width: 8, height: 8)
            case .starting:
                Circle().fill(Color.statusWarning).frame(width: 8, height: 8)
                    .opacity(0.6).animation(.easeInOut(duration: 0.8)
                        .repeatForever(), value: llmLoaded)
            case .error:
                Circle().fill(Color.statusError).frame(width: 8, height: 8)
            default:
                Circle().fill(Color.statusWarning).frame(width: 8, height: 8)
            }
        }
        .help(statusTooltip)
    }

    var statusTooltip: String {
        switch sidecarStatus {
        case .ready where llmLoaded: return "Model ready — \(String(describing: sidecarStatus))"
        case .starting: return "Starting Knowraa…"
        case .error(let m): return "Error: \(m)"
        default: return "Loading model…"
        }
    }
}
```

---

### 7.3 Chat View

**File:** `KnowraaDesktop/Views/Chat/ChatView.swift`

```swift
import SwiftUI

struct ChatView: View {
    @Environment(ChatStore.self) private var chatStore
    @Environment(DocumentStore.self) private var documentStore
    @State private var inputText: String = ""
    @State private var scrollProxy: ScrollViewProxy? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header bar
            chatHeader

            Divider().background(Color.knowraaBorder)

            // Message thread or empty state
            if chatStore.messages.isEmpty {
                EmptyChatView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: KnowraaSpacing.xl) {
                            ForEach(chatStore.messages) { message in
                                MessageBubbleView(message: message)
                                    .id(message.id)
                                    .padding(.horizontal, KnowraaSpacing.xxl)
                            }
                        }
                        .padding(.vertical, KnowraaSpacing.xxl)
                    }
                    .onChange(of: chatStore.messages.count) {
                        withAnimation { proxy.scrollTo(chatStore.messages.last?.id) }
                    }
                    .onChange(of: chatStore.messages.last?.content) {
                        proxy.scrollTo(chatStore.messages.last?.id, anchor: .bottom)
                    }
                }
            }

            Divider().background(Color.knowraaBorder)

            // Input area
            ChatInputView(text: $inputText) {
                Task { await chatStore.sendMessage(inputText); inputText = "" }
            }
        }
        .background(Color.knowraaSurface)
    }

    private var chatHeader: some View {
        HStack {
            Text("Ask Knowraa")
                .font(.knowraaDisplaySm)
                .foregroundStyle(Color.textPrimary)

            Spacer()

            DocFilterView()
        }
        .padding(.horizontal, KnowraaSpacing.xxl)
        .padding(.vertical, KnowraaSpacing.md)
        .frame(height: 52)
    }
}
```

**File:** `KnowraaDesktop/Views/Chat/MessageBubbleView.swift`

```swift
struct MessageBubbleView: View {
    let message: Message
    @Environment(ChatStore.self) private var chatStore

    var body: some View {
        if message.role == .user {
            userBubble
        } else {
            assistantBubble
        }
    }

    private var userBubble: some View {
        HStack {
            Spacer(minLength: 80)
            VStack(alignment: .trailing, spacing: KnowraaSpacing.xs) {
                Text(message.content)
                    .font(.knowraaBodyLg)
                    .foregroundStyle(Color.textPrimary)
                    .textSelection(.enabled)
                    .padding(.horizontal, KnowraaSpacing.lg)
                    .padding(.vertical, KnowraaSpacing.md)
                    .background(Color.knowraaCard)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: KnowraaRadius.lg,
                            bottomLeadingRadius: KnowraaRadius.lg,
                            bottomTrailingRadius: KnowraaRadius.sm,
                            topTrailingRadius: KnowraaRadius.lg
                        )
                    )
                    .overlay(
                        UnevenRoundedRectangle(
                            topLeadingRadius: KnowraaRadius.lg,
                            bottomLeadingRadius: KnowraaRadius.lg,
                            bottomTrailingRadius: KnowraaRadius.sm,
                            topTrailingRadius: KnowraaRadius.lg
                        ).stroke(Color.knowraaBorder, lineWidth: 1)
                    )

                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.textMuted)
            }
        }
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .offset(y: 6)),
            removal: .opacity
        ))
    }

    private var assistantBubble: some View {
        HStack(alignment: .top, spacing: KnowraaSpacing.md) {
            KnowraaLogoView(isGenerating: message.streaming)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                Text("Knowraa")
                    .font(.knowraaDisplaySm)
                    .foregroundStyle(Color.knowraaTeal)

                // Message content + streaming cursor
                HStack(alignment: .bottom, spacing: 2) {
                    Text(message.content)
                        .font(.knowraaBodyLg)
                        .foregroundStyle(Color.textPrimary)
                        .textSelection(.enabled)
                        .lineSpacing(4)

                    if message.streaming {
                        StreamingCursorView()
                    }
                }

                // Citation badges + source count
                if !message.streaming && !message.sources.isEmpty {
                    Divider().background(Color.knowraaBorder)

                    HStack(spacing: KnowraaSpacing.sm) {
                        ForEach(message.sources.indices, id: \.self) { i in
                            CitationBadgeView(index: i + 1) {
                                chatStore.openSourcePanel(sources: message.sources)
                            }
                        }
                        Text("\(message.sources.count) source\(message.sources.count != 1 ? "s" : "")")
                            .font(.knowraaBodySm)
                            .foregroundStyle(Color.textMuted)
                    }
                }
            }

            Spacer(minLength: 40)
        }
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .offset(y: 6)),
            removal: .opacity
        ))
    }
}
```

**File:** `KnowraaDesktop/Views/Chat/ChatInputView.swift`

```swift
struct ChatInputView: View {
    @Binding var text: String
    let onSend: () -> Void
    @Environment(ChatStore.self) private var chatStore
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: KnowraaSpacing.sm) {
            TextEditor(text: $text)
                .font(.knowraaBodyLg)
                .foregroundStyle(Color.textPrimary)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .focused($isFocused)
                .frame(minHeight: 36, maxHeight: 120)
                .onKeyPress(.return) {
                    // Shift+Return = newline, Return alone = send
                    // Handled via NSEvent monitoring or modifier check
                    onSend()
                    return .handled
                }
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("Ask Knowraa…")
                            .font(.knowraaBodyLg)
                            .foregroundStyle(Color.textMuted)
                            .allowsHitTesting(false)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                    }
                }

            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textInverse)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: KnowraaRadius.md)
                            .fill(chatStore.isStreaming || text.isEmpty
                                  ? Color.knowraaTeal.opacity(0.4)
                                  : Color.knowraaTeal)
                    )
            }
            .buttonStyle(.plain)
            .disabled(chatStore.isStreaming || text.isEmpty)
            .keyboardShortcut(.return, modifiers: [])
        }
        .padding(.horizontal, KnowraaSpacing.lg)
        .padding(.vertical, KnowraaSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: KnowraaRadius.md)
                .stroke(isFocused ? Color.knowraaTeal : Color.knowraaBorder, lineWidth: 1)
        )
        .padding(.horizontal, KnowraaSpacing.xxl)
        .padding(.vertical, KnowraaSpacing.lg)
        .onAppear { isFocused = true }
    }
}
```

**File:** `KnowraaDesktop/Views/Chat/StreamingCursorView.swift`

```swift
struct StreamingCursorView: View {
    @State private var visible = true

    var body: some View {
        Rectangle()
            .fill(Color.knowraaTeal)
            .frame(width: 2, height: 16)
            .opacity(visible ? 1 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever()) {
                    visible = false
                }
            }
    }
}
```

**File:** `KnowraaDesktop/Views/Chat/CitationBadgeView.swift`

```swift
struct CitationBadgeView: View {
    let index: Int
    let onTap: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            Text("[\(index)]")
                .font(.knowraaBodySm.weight(.medium))
                .foregroundStyle(isHovered ? Color.textInverse : Color.knowraaTeal)
                .padding(.horizontal, KnowraaSpacing.sm)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: KnowraaRadius.sm)
                        .fill(isHovered ? Color.knowraaTeal : Color.knowraaTealDim)
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
```

**File:** `KnowraaDesktop/Views/Chat/EmptyChatView.swift`

```swift
struct EmptyChatView: View {
    @Environment(DocumentStore.self) private var documentStore
    @Environment(ChatStore.self) private var chatStore
    @State private var inputText: String = ""

    private let suggestions = [
        "Summarise the main points",
        "What are the key findings?",
        "List any action items"
    ]

    var hasDocuments: Bool {
        documentStore.documents.contains { $0.status == .indexed }
    }

    var body: some View {
        VStack(spacing: KnowraaSpacing.xxl) {
            KnowraaLogoView(isGenerating: false)
                .frame(width: 48, height: 48)

            VStack(spacing: KnowraaSpacing.sm) {
                Text("Ask anything about your documents")
                    .font(.knowraaDisplaySm)
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Knowraa reads your uploaded documents and answers questions.\nYour data never leaves this Mac.")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 340)
            }

            if hasDocuments {
                HStack(spacing: KnowraaSpacing.md) {
                    ForEach(suggestions, id: \.self) { suggestion in
                        SuggestionChip(text: suggestion) {
                            chatStore.messages = []
                            Task { await chatStore.sendMessage(suggestion) }
                        }
                    }
                }
            } else {
                VStack(spacing: KnowraaSpacing.sm) {
                    Text("Upload a document to start asking questions")
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.textSecondary)

                    // Navigation to documents tab handled by parent
                    Button("Add documents →") { /* trigger nav via store */ }
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.knowraaTeal)
                        .buttonStyle(.plain)
                }
            }
        }
        .padding(KnowraaSpacing.xxxl)
    }
}

struct SuggestionChip: View {
    let text: String
    let onTap: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            Text(text)
                .font(.knowraaBodyMd)
                .foregroundStyle(isHovered ? Color.knowraaTeal : Color.textSecondary)
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md)
                        .fill(Color.knowraaCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: KnowraaRadius.md)
                                .stroke(isHovered ? Color.knowraaTeal : Color.knowraaBorder, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
```

---

### 7.4 Documents View

**File:** `KnowraaDesktop/Views/Documents/DocumentsView.swift`

```swift
import SwiftUI

struct DocumentsView: View {
    @Environment(DocumentStore.self) private var documentStore
    @State private var isDropTargeted = false

    private let columns = [
        GridItem(.adaptive(minimum: 200, maximum: 260), spacing: KnowraaSpacing.lg)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Documents")
                    .font(.knowraaDisplaySm)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                KButton("+ Add documents", variant: .primary) {
                    pickFiles()
                }
            }
            .padding(.horizontal, KnowraaSpacing.xxl)
            .padding(.vertical, KnowraaSpacing.lg)

            Divider().background(Color.knowraaBorder)

            ScrollView {
                VStack(spacing: KnowraaSpacing.xl) {
                    // Drop zone
                    DropZoneView(isTargeted: $isDropTargeted) { urls in
                        Task {
                            for url in urls {
                                await documentStore.uploadFile(at: url)
                            }
                        }
                    }
                    .padding(.horizontal, KnowraaSpacing.xxl)
                    .padding(.top, KnowraaSpacing.xl)

                    // Document grid or empty state
                    if documentStore.documents.isEmpty && !documentStore.isLoading {
                        EmptyDocumentsView()
                    } else {
                        LazyVGrid(columns: columns, spacing: KnowraaSpacing.lg) {
                            ForEach(documentStore.documents) { doc in
                                DocumentCardView(document: doc)
                            }
                        }
                        .padding(.horizontal, KnowraaSpacing.xxl)
                        .padding(.bottom, KnowraaSpacing.xxl)
                    }
                }
            }
        }
        .task { await documentStore.loadDocuments() }
        .dropDestination(for: URL.self) { urls, _ in
            Task {
                for url in urls {
                    await documentStore.uploadFile(at: url)
                }
            }
            return true
        } isTargeted: { isDropTargeted = $0 }
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.pdf, .init(filenameExtension: "docx")!,
                                     .plainText, .init(filenameExtension: "md")!]
        guard panel.runModal() == .OK else { return }
        Task {
            for url in panel.urls {
                await documentStore.uploadFile(at: url)
            }
        }
    }
}
```

**File:** `KnowraaDesktop/Views/Documents/DocumentCardView.swift`

```swift
struct DocumentCardView: View {
    let document: KnowraaDocument
    @Environment(DocumentStore.self) private var documentStore
    @State private var isHovered = false
    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
            HStack(alignment: .top) {
                Image(systemName: fileIcon)
                    .font(.system(size: 20))
                    .foregroundStyle(fileIconColor)

                Spacer()

                Menu {
                    Button("Re-index") {
                        Task { try? await APIClient.shared.reindexDocument(document.id) }
                    }
                    Divider()
                    Button("Delete", role: .destructive) {
                        showDeleteConfirm = true
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Color.textMuted)
                }
                .menuStyle(.borderlessButton)
                .frame(width: 24)
            }

            VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                Text(document.filename)
                    .font(.knowraaBodyMd.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)

                Text(formatBytes(document.fileSize))
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.textMuted)
            }

            Spacer()

            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                KBadge(status: document.status)

                if document.status == .indexing {
                    IngestionProgressView(docId: document.id)
                } else if document.status == .indexed {
                    Text("\(document.chunkCount) chunks")
                        .font(.knowraaMonoSm)
                        .foregroundStyle(Color.textMuted)
                }

                Text(document.createdAt.formatted(.relative(presentation: .named)))
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.textMuted)
            }
        }
        .padding(KnowraaSpacing.lg)
        .frame(minHeight: 160)
        .background(Color.knowraaCard)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg)
                .stroke(isHovered ? Color.knowraaBorderBright : Color.knowraaBorder, lineWidth: 1)
        )
        .shadow(color: isHovered ? Color.black.opacity(0.3) : .clear, radius: 8, y: 4)
        .animation(.knowraaFade, value: isHovered)
        .onHover { isHovered = $0 }
        .confirmationDialog("Delete \(document.filename)?",
                            isPresented: $showDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Task { await documentStore.deleteDocument(document.id) }
            }
        } message: {
            Text("This removes the document and its search index. Original file in ~/.knowraa/documents is deleted.")
        }
    }

    var fileIcon: String {
        switch document.filename.split(separator: ".").last?.lowercased() {
        case "pdf":  return "doc.richtext"
        case "docx": return "doc.text"
        case "md":   return "doc.plaintext"
        default:     return "doc"
        }
    }

    var fileIconColor: Color {
        switch document.filename.split(separator: ".").last?.lowercased() {
        case "pdf":  return .red.opacity(0.8)
        case "docx": return .knowraaBlue
        default:     return .knowraaTeal
        }
    }
}
```

---

### 7.5 Settings View

**File:** `KnowraaDesktop/Views/Settings/SettingsView.swift`

```swift
struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(AppStore.self) private var appStore
    @State private var showModelPicker = false
    @State private var showResetConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                settingsHeader
                Divider().background(Color.knowraaBorder).padding(.vertical, KnowraaSpacing.xl)
                modelSection
                Divider().background(Color.knowraaBorder).padding(.vertical, KnowraaSpacing.xl)
                ragSection
                Divider().background(Color.knowraaBorder).padding(.vertical, KnowraaSpacing.xl)
                llmSection
                Divider().background(Color.knowraaBorder).padding(.vertical, KnowraaSpacing.xl)
                storageSection
            }
            .padding(KnowraaSpacing.xxl)
            .frame(maxWidth: 600, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.knowraaSurface)
        .sheet(isPresented: $showModelPicker) { ModelPickerSheet() }
        .task { await settings.load() }
    }

    private var settingsHeader: some View {
        Text("Settings")
            .font(.knowraaDisplayLg)
            .foregroundStyle(Color.textPrimary)
    }

    private var modelSection: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.lg) {
            SectionLabel("Model")

            HStack {
                VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                    Text(appStore.activeModel.split(separator: "/").last.map(String.init) ?? appStore.activeModel)
                        .font(.knowraaBodyMd.weight(.medium))
                        .foregroundStyle(Color.textPrimary)

                    HStack(spacing: KnowraaSpacing.sm) {
                        Text(appStore.chip == "apple_silicon" ? "Apple Silicon (MLX)" : "Intel Mac (llama.cpp)")
                            .font(.knowraaBodySm)
                            .foregroundStyle(Color.textSecondary)
                        Circle()
                            .fill(appStore.llmLoaded ? Color.statusSuccess : Color.statusWarning)
                            .frame(width: 6, height: 6)
                        Text(appStore.llmLoaded ? "Loaded" : "Loading…")
                            .font(.knowraaBodySm)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                Spacer()
                KButton("Change model", variant: .secondary) { showModelPicker = true }
            }
            .padding(KnowraaSpacing.lg)
            .knowraaCard()
        }
    }

    private var ragSection: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.xl) {
            SectionLabel("RAG Tuning")

            @Bindable var s = settings

            KSlider(label: "Chunk size", value: $s.chunkSize,
                    range: 256...1024, step: 64, unit: "tokens")

            KSlider(label: "Chunk overlap", value: $s.chunkOverlap,
                    range: 0...128, step: 16, unit: "tokens")

            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                Text("Results per query")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                KSegmentedControl(options: [3, 5, 8, 10].map { "\($0)" },
                                  selected: Binding(
                                    get: { "\(settings.topK)" },
                                    set: { settings.topK = Int($0) ?? 5 }
                                  ))
            }

            if settings.chunkSize != 512 {
                HStack(spacing: KnowraaSpacing.sm) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.statusWarning)
                        .font(.system(size: 12))
                    Text("Changing chunk size requires re-indexing all documents.")
                        .font(.knowraaBodySm)
                        .foregroundStyle(Color.statusWarning)
                }
            }
        }
    }

    private var llmSection: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.xl) {
            SectionLabel("Response")

            @Bindable var s = settings

            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                Text("Max response length")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                KSegmentedControl(options: ["512", "1024", "2048"],
                                  selected: Binding(
                                    get: { "\(settings.maxTokens)" },
                                    set: { settings.maxTokens = Int($0) ?? 1024 }
                                  ))
            }

            KSlider(label: "Temperature", value: $s.temperature,
                    range: 0...1, step: 0.05, unit: "",
                    hint: "Lower = factual   ·   Higher = creative")
        }
    }

    private var storageSection: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.lg) {
            SectionLabel("Storage")

            StorageRow(label: "Index",
                       path: "~/.knowraa/chroma_db") {
                openInFinder("~/.knowraa/chroma_db")
            }

            StorageRow(label: "Documents",
                       path: "~/.knowraa/documents") {
                openInFinder("~/.knowraa/documents")
            }

            KButton("Reset index", variant: .danger) { showResetConfirm = true }
                .confirmationDialog("Reset the search index?",
                                    isPresented: $showResetConfirm,
                                    titleVisibility: .visible) {
                    Button("Reset index", role: .destructive) { /* call /reset-index endpoint */ }
                } message: {
                    Text("Removes the vector index. Your original documents in ~/.knowraa/documents are kept. You'll need to re-index all documents.")
                }
        }
    }

    private func openInFinder(_ path: String) {
        let expanded = (path as NSString).expandingTildeInPath
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: expanded)
    }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.knowraaDisplaySm)
            .foregroundStyle(Color.textPrimary)
    }
}

struct StorageRow: View {
    let label: String
    let path: String
    let onOpen: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.knowraaBodyMd).foregroundStyle(Color.textSecondary)
                Text(path).font(.knowraaMonoSm).foregroundStyle(Color.textMuted)
            }
            Spacer()
            Button("Open in Finder", action: onOpen)
                .buttonStyle(.link)
                .font(.knowraaBodySm)
                .foregroundStyle(Color.knowraaTeal)
        }
    }
}
```

---

### 7.6 Source Panel

**File:** `KnowraaDesktop/Views/Chat/SourcePanelView.swift`

```swift
struct SourcePanelView: View {
    @Environment(ChatStore.self) private var chatStore

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Sources (\(chatStore.activeSources.count))")
                    .font(.knowraaDisplaySm)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Button {
                    chatStore.closeSourcePanel()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Close sources")
            }
            .padding(KnowraaSpacing.lg)

            Divider().background(Color.knowraaBorder)

            ScrollView {
                VStack(spacing: KnowraaSpacing.md) {
                    ForEach(chatStore.activeSources.indices, id: \.self) { i in
                        SourceCardView(index: i + 1, source: chatStore.activeSources[i])
                    }
                }
                .padding(KnowraaSpacing.lg)
            }
        }
        .background(Color.knowraaCard)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(width: 1)
        }
    }
}

struct SourceCardView: View {
    let index: Int
    let source: Source
    @State private var isHovered = false

    var scoreColor: Color {
        switch source.score {
        case 0.8...: return .knowraaTeal
        case 0.6..<0.8: return .knowraaBlue
        default: return .statusWarning
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
            // Header
            HStack(alignment: .top, spacing: KnowraaSpacing.sm) {
                CitationBadgeView(index: index, onTap: {})
                VStack(alignment: .leading, spacing: 2) {
                    Text(source.filename)
                        .font(.knowraaBodyMd.weight(.medium))
                        .foregroundStyle(Color.textPrimary)
                    Text(source.pageNumber > 0 ? "Page \(source.pageNumber)" : "")
                        .font(.knowraaBodySm)
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer()
            }

            // Score bar
            HStack(spacing: KnowraaSpacing.sm) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.knowraaBorder).frame(height: 4)
                        Capsule().fill(scoreColor)
                            .frame(width: geo.size.width * source.score, height: 4)
                    }
                }
                .frame(height: 4)
                Text("\(Int(source.score * 100))% match")
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.textMuted)
                    .fixedSize()
            }

            Divider().background(Color.knowraaBorder)

            // Chunk text
            Text(source.text)
                .font(.knowraaMonoSm)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(6)
                .textSelection(.enabled)
        }
        .padding(KnowraaSpacing.md)
        .background(Color.knowraaSurface)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.md)
                .stroke(isHovered ? Color.knowraaBorderBright : Color.knowraaBorder, lineWidth: 1)
        )
        .onHover { isHovered = $0 }
    }
}
```

---

### 7.7 Onboarding Sheet

**File:** `KnowraaDesktop/Views/Onboarding/OnboardingView.swift`

```swift
struct OnboardingView: View {
    @Environment(AppStore.self) private var appStore
    @State private var selectedModel = "mlx-community/Qwen2.5-7B-Instruct-4bit"
    @State private var isDownloading = false
    @State private var downloadProgress: Double = 0
    @State private var downloadedGB: Double = 0
    @State private var totalGB: Double = 0

    private let models: [ModelInfo] = SUPPORTED_MODELS.filter { /* chip-appropriate */ true }

    var body: some View {
        VStack(spacing: KnowraaSpacing.xxl) {
            KnowraaLogoView(isGenerating: false)
                .frame(width: 48, height: 48)

            VStack(spacing: KnowraaSpacing.sm) {
                Text("Welcome to Knowraa")
                    .font(.knowraaDisplayLg)
                    .foregroundStyle(Color.textPrimary)

                Text("Choose a model to get started.\nAll models run locally — nothing leaves your Mac.")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if isDownloading {
                DownloadProgressView(modelName: selectedModel,
                                     progress: downloadProgress,
                                     downloadedGB: downloadedGB,
                                     totalGB: totalGB)
            } else {
                VStack(spacing: KnowraaSpacing.sm) {
                    ForEach(models) { model in
                        ModelOptionView(model: model, isSelected: selectedModel == model.id) {
                            selectedModel = model.id
                        }
                    }
                }

                KButton("Download \(shortName(selectedModel)) →", variant: .primary) {
                    Task { await startDownload() }
                }
                .frame(maxWidth: 280)

                Button("Skip for now — set a model in Settings") {
                    appStore.showOnboarding = false
                }
                .font(.knowraaBodySm)
                .foregroundStyle(Color.textMuted)
                .buttonStyle(.plain)
            }
        }
        .padding(KnowraaSpacing.xxxl)
        .frame(width: 480)
        .background(Color.knowraaCard)
    }

    private func startDownload() async {
        isDownloading = true
        try? await APIClient.shared.downloadModel(selectedModel)
        // SSEClient streams download/progress events here
        // On done: load model → dismiss sheet
        appStore.showOnboarding = false
    }

    private func shortName(_ id: String) -> String {
        id.split(separator: "/").last.map(String.init) ?? id
    }
}
```

---

### 7.8 Brand Components

**File:** `KnowraaDesktop/Views/Components/Brand/KMarkShape.swift`

```swift
import SwiftUI

// Custom Shape for the K letterform
struct KMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        // Scale the K path to fit the given rect
        let scaleX = rect.width / 32
        let scaleY = rect.height / 32

        var path = Path()
        // Bold geometric K: vertical stroke + two diagonal arms
        // Vertical stroke
        path.move(to:    CGPoint(x: 6  * scaleX, y: 4  * scaleY))
        path.addLine(to: CGPoint(x: 6  * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 18 * scaleY))
        // Lower arm
        path.addLine(to: CGPoint(x: 22 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 30 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 18 * scaleX, y: 15 * scaleY))
        // Upper arm
        path.addLine(to: CGPoint(x: 28 * scaleX, y: 4  * scaleY))
        path.addLine(to: CGPoint(x: 20 * scaleX, y: 4  * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 13 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 4  * scaleY))
        path.closeSubpath()
        return path
    }
}
```

**File:** `KnowraaDesktop/Views/Components/Brand/KnowraaLogoView.swift`

```swift
import SwiftUI

struct KnowraaLogoView: View {
    var isGenerating: Bool = false
    @State private var glowAmount: CGFloat = 0.3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        KMarkShape()
            .fill(LinearGradient.knowraaGradient)
            .shadow(
                color: Color.knowraaTeal.opacity(glowAmount),
                radius: glowAmount * 18
            )
            .onAppear { startAnimation() }
            .onChange(of: isGenerating) { startAnimation() }
    }

    private func startAnimation() {
        guard !reduceMotion else { glowAmount = 0.5; return }

        withAnimation(isGenerating
            ? .easeInOut(duration: 0.8).repeatForever(autoreverses: true)
            : .easeInOut(duration: 4.0).repeatForever(autoreverses: true)
        ) {
            glowAmount = isGenerating ? 1.0 : 0.7
        }
    }
}
```

---

### 7.9 Reusable UI Components

**File:** `KnowraaDesktop/Views/Components/UI/KButton.swift`

```swift
import SwiftUI

enum KButtonVariant { case primary, secondary, ghost, danger }

struct KButton: View {
    let title: String
    let variant: KButtonVariant
    let action: () -> Void
    @State private var isHovered = false

    init(_ title: String, variant: KButtonVariant = .secondary, action: @escaping () -> Void) {
        self.title = title; self.variant = variant; self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.knowraaBodyMd.weight(.medium))
                .foregroundStyle(labelColor)
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.sm + 2)
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md)
                        .stroke(borderColor, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    var labelColor: Color {
        switch variant {
        case .primary:   return .textInverse
        case .secondary: return isHovered ? .textPrimary : .textSecondary
        case .ghost:     return isHovered ? .knowraaTeal : .textSecondary
        case .danger:    return isHovered ? .textInverse : .statusError
        }
    }

    var background: Color {
        switch variant {
        case .primary:   return isHovered ? .knowraaTeal.opacity(1.1) : .knowraaTeal
        case .secondary: return isHovered ? .knowraaElevated : .knowraaCard
        case .ghost:     return isHovered ? .knowraaTealDim : .clear
        case .danger:    return isHovered ? .statusError : .statusError.opacity(0.1)
        }
    }

    var borderColor: Color {
        switch variant {
        case .primary:   return .clear
        case .secondary: return isHovered ? .knowraaBorderBright : .knowraaBorder
        case .ghost:     return .clear
        case .danger:    return .statusError
        }
    }
}
```

**File:** `KnowraaDesktop/Views/Components/UI/KBadge.swift`

```swift
struct KBadge: View {
    let status: DocumentStatusEnum

    var body: some View {
        Text(label)
            .font(.knowraaLabel)
            .textCase(.uppercase)
            .foregroundStyle(textColor)
            .padding(.horizontal, KnowraaSpacing.sm)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(bgColor)
            )
    }

    var label: String {
        switch status {
        case .pending:  return "Queued"
        case .indexing: return "Indexing…"
        case .indexed:  return "Indexed"
        case .error:    return "Error"
        }
    }
    var textColor: Color {
        switch status {
        case .pending:  return .textSecondary
        case .indexing: return .knowraaBlue
        case .indexed:  return .knowraaTeal
        case .error:    return .statusError
        }
    }
    var bgColor: Color {
        switch status {
        case .pending:  return .textMuted.opacity(0.2)
        case .indexing: return .knowraaBlue.opacity(0.15)
        case .indexed:  return .knowraaTeal.opacity(0.15)
        case .error:    return .statusError.opacity(0.15)
        }
    }
}
```

**File:** `KnowraaDesktop/Views/Components/UI/KSlider.swift`

```swift
struct KSlider<T: BinaryFloatingPoint>: View where T.Stride: BinaryFloatingPoint {
    let label: String
    @Binding var value: T
    let range: ClosedRange<T>
    let step: T
    let unit: String
    var hint: String? = nil

    init(label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int, unit: String, hint: String? = nil) {
        self.label = label
        // Bridge Int to Double
        self._value = Binding(get: { T(value.wrappedValue) }, set: { value.wrappedValue = Int($0) })
        self.range = T(range.lowerBound)...T(range.upperBound)
        self.step = T(step)
        self.unit = unit
        self.hint = hint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
            HStack {
                Text(label).font(.knowraaBodyMd).foregroundStyle(Color.textSecondary)
                Spacer()
                Text("\(Int(value)) \(unit)").font(.knowraaMonoSm).foregroundStyle(Color.textMuted)
            }

            Slider(value: $value, in: range, step: step)
                .tint(Color.knowraaTeal)
                .controlSize(.small)

            if let hint {
                Text(hint).font(.knowraaBodySm).foregroundStyle(Color.textMuted)
            }
        }
    }
}
```

**File:** `KnowraaDesktop/Views/Components/UI/KSegmentedControl.swift`

```swift
struct KSegmentedControl: View {
    let options: [String]
    @Binding var selected: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                Button {
                    selected = option
                } label: {
                    Text(option)
                        .font(.knowraaBodyMd)
                        .foregroundStyle(selected == option ? Color.textInverse : Color.textSecondary)
                        .padding(.horizontal, KnowraaSpacing.lg)
                        .padding(.vertical, KnowraaSpacing.sm)
                        .background(selected == option ? Color.knowraaTeal : Color.knowraaCard)
                }
                .buttonStyle(.plain)

                if option != options.last {
                    Rectangle()
                        .fill(Color.knowraaBorder)
                        .frame(width: 1)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.md)
                .stroke(Color.knowraaBorder, lineWidth: 1)
        )
    }
}
```

**File:** `KnowraaDesktop/Views/Components/UI/KToast.swift`

```swift
// Overlay-based toast system. Inject at RootView level.
// Usage: ToastManager.shared.show("Indexed successfully", style: .success)

@Observable
final class ToastManager {
    static let shared = ToastManager()
    struct Toast: Identifiable {
        let id = UUID()
        let message: String
        let style: ToastStyle
    }
    enum ToastStyle { case success, error }
    var toasts: [Toast] = []

    func show(_ message: String, style: ToastStyle = .success) {
        let t = Toast(message: message, style: style)
        withAnimation(.knowraaSlide) { toasts.append(t) }
        Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            withAnimation { toasts.removeAll { $0.id == t.id } }
        }
    }
}
```

---

## 8. Python FastAPI Sidecar

The Python sidecar is **identical** to the Tauri spec. No changes required. It runs as a subprocess spawned by `SidecarManager.swift`, listens on `localhost:42001`, and is bundled at `Knowraa.app/Contents/MacOS/knowraa-sidecar`.

### 8.1 Startup & Runtime Detection

**File:** `sidecar/config.py`

```python
import platform
from pathlib import Path
from pydantic_settings import BaseSettings

class AppConfig(BaseSettings):
    app_data_dir: Path = Path.home() / ".knowraa"
    documents_dir: Path = app_data_dir / "documents"
    chroma_dir: Path = app_data_dir / "chroma_db"
    models_dir: Path = app_data_dir / "models"
    db_path: Path = app_data_dir / "metadata.db"
    sidecar_port: int = 42001
    chunk_size: int = 512
    chunk_overlap: int = 64
    top_k: int = 5
    default_model: str = "mlx-community/Qwen2.5-7B-Instruct-4bit"
    max_tokens: int = 1024
    temperature: float = 0.1

    @property
    def is_apple_silicon(self) -> bool:
        return platform.processor() == "arm" and platform.system() == "Darwin"

    def ensure_dirs(self):
        for d in [self.app_data_dir, self.documents_dir,
                  self.chroma_dir, self.models_dir]:
            d.mkdir(parents=True, exist_ok=True)

config = AppConfig()
```

### 8.2 Document Ingestion Pipeline

Sequential async pipeline:
```
1. Save → ~/.knowraa/documents/{doc_id}/original.{ext}
2. Parse → extract text + page metadata (pypdf2, python-docx, native)
3. Chunk → recursive character split, 512 tokens, 64 overlap
4. Embed → batches of 32 → 768-dim vectors
5. Upsert → ChromaDB with metadata
6. Update → SQLite status="indexed", chunk_count=N
```

### 8.3 Embedding Engine

```python
class EmbeddingEngine:
    async def load(self):
        if config.is_apple_silicon:
            from mlx_embedders import TextEmbedder
            self._model = TextEmbedder("nomic-ai/nomic-embed-text-v1.5")  # 768-dim
        else:
            from sentence_transformers import SentenceTransformer
            self._model = SentenceTransformer("all-MiniLM-L6-v2")         # 768-dim

    def embed(self, texts: list[str]) -> list[list[float]]:
        return self._model.encode(texts).tolist()
```

### 8.4 Vector Store (ChromaDB)

```python
collection = client.get_or_create_collection(
    name="knowraa_documents",
    metadata={"hnsw:space": "cosine"}
)
# Collection ID format: "{doc_id}_chunk_{index}"
# Filter key:           "doc_id" metadata field
```

### 8.5 Retrieval & Prompt Builder

```python
async def retrieve(query, collection, embedding_engine, top_k=5, doc_ids=None):
    vec = embedding_engine.embed([query])[0]
    where = {"doc_id": {"$in": doc_ids}} if doc_ids else None
    results = collection.query(query_embeddings=[vec], n_results=top_k,
                               where=where, include=["documents","metadatas","distances"])
    return [RetrievedChunk(..., score=1-dist) for dist in results["distances"][0]]

def build_rag_prompt(query, chunks):
    context = "\n\n---\n\n".join(
        f"[Source {i+1}: {c.metadata['filename']}, page {c.metadata['page_number']}]\n{c.text}"
        for i, c in enumerate(chunks)
    )
    return f"""You are Knowraa, a helpful AI assistant that answers strictly from document context.
If the answer is not in the context, say: "I don't find enough information in your documents to answer this."
Cite sources inline as [Source N].

CONTEXT:
{context}

QUESTION: {query}
ANSWER:"""
```

### 8.6 LLM Inference (MLX)

```python
class MLXProvider(LLMProvider):
    async def load_model(self, model_path: str) -> None:
        from mlx_lm import load
        loop = asyncio.get_event_loop()
        self._model, self._tokenizer = await loop.run_in_executor(None, load, model_path)

    async def generate_stream(self, prompt, max_tokens=1024, temperature=0.1):
        from mlx_lm import stream_generate
        loop = asyncio.get_event_loop()
        queue = asyncio.Queue()

        def _run():
            for token in stream_generate(self._model, self._tokenizer,
                                         prompt, max_tokens=max_tokens, temp=temperature):
                loop.call_soon_threadsafe(queue.put_nowait, token)
            loop.call_soon_threadsafe(queue.put_nowait, None)

        loop.run_in_executor(None, _run)
        while (token := await queue.get()) is not None:
            yield token
```

### 8.7 API Endpoints

Base URL: `http://localhost:42001`

```
GET  /health                          {"status","llm_loaded","model","chip","onboarding_required"}
POST /documents/upload                multipart/form-data → {"doc_id","filename","status"}
GET  /documents                       [KnowraaDocument]
GET  /documents/{id}                  KnowraaDocument detail
DELETE /documents/{id}                204
GET  /documents/{id}/status           {"status","progress","chunk_count"}
POST /documents/{id}/reindex          204
POST /chat/stream                     SSE: token | sources | done | error events
GET  /models                          [ModelInfo]
POST /models/download                 {"model_id"} → triggers download
GET  /models/download/progress        SSE: progress events
POST /models/load                     {"model_id"} → load into memory
GET  /models/active                   {model_id, loaded_at}
GET  /settings                        AppSettings
PUT  /settings                        AppSettings → 204
```

SSE format (identical to Tauri spec):
```
event: token    data: {"token": "The"}
event: sources  data: {"sources": [{chunk_id, filename, page_number, text, score}]}
event: done     data: {"conversation_id": "uuid", "total_tokens": 312}
event: error    data: {"message": "..."}
```

---

## 9. Data Models — Swift

**File:** `KnowraaDesktop/Models/`

```swift
// Document.swift
struct KnowraaDocument: Identifiable, Codable {
    let id: String
    let filename: String
    var status: DocumentStatusEnum
    var chunkCount: Int
    let fileSize: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, filename, status
        case chunkCount = "chunk_count"
        case fileSize = "file_size"
        case createdAt = "created_at"
    }
}

enum DocumentStatusEnum: String, Codable {
    case pending, indexing, indexed, error
}

// Message.swift
struct Message: Identifiable {
    let id: String
    let role: MessageRole
    var content: String
    var sources: [Source]
    let timestamp: Date
    var streaming: Bool
}

enum MessageRole: String, Codable { case user, assistant }

// Source.swift
struct Source: Identifiable, Codable {
    var id: String { chunkId }
    let chunkId: String
    let filename: String
    let pageNumber: Int
    let text: String
    let score: Double

    enum CodingKeys: String, CodingKey {
        case chunkId = "chunk_id"
        case filename
        case pageNumber = "page_number"
        case text, score
    }
}

// ChatRequest.swift
struct ChatRequest: Encodable {
    let query: String
    let docIds: [String]
    let conversationId: String?
    let maxTokens: Int
    let temperature: Double

    enum CodingKeys: String, CodingKey {
        case query
        case docIds = "doc_ids"
        case conversationId = "conversation_id"
        case maxTokens = "max_tokens"
        case temperature
    }
}

// HealthResponse.swift
struct HealthResponse: Decodable {
    let status: String
    let llmLoaded: Bool
    let model: String
    let chip: String
    let onboardingRequired: Bool

    enum CodingKeys: String, CodingKey {
        case status
        case llmLoaded = "llm_loaded"
        case model, chip
        case onboardingRequired = "onboarding_required"
    }
}

// AppSettings.swift
struct AppSettings: Codable {
    var chunkSize: Int
    var chunkOverlap: Int
    var topK: Int
    var maxTokens: Int
    var temperature: Double

    enum CodingKeys: String, CodingKey {
        case chunkSize = "chunk_size"
        case chunkOverlap = "chunk_overlap"
        case topK = "top_k"
        case maxTokens = "max_tokens"
        case temperature
    }
}

// DocumentStatus.swift
struct DocumentStatus: Decodable {
    let status: DocumentStatusEnum
    let progress: Int?
    let chunkCount: Int?

    enum CodingKeys: String, CodingKey {
        case status, progress
        case chunkCount = "chunk_count"
    }
}

// ModelInfo.swift
struct ModelInfo: Identifiable, Codable {
    let id: String
    let name: String
    let label: String?
    let sizeGb: Double
    let minRamGb: Int
    let chip: String
    let description: String
    let downloaded: Bool
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, label, description, chip, downloaded, active
        case sizeGb = "size_gb"
        case minRamGb = "min_ram_gb"
    }
}

// UploadResponse.swift
struct UploadResponse: Decodable {
    let docId: String
    let filename: String
    let status: String
    enum CodingKeys: String, CodingKey {
        case docId = "doc_id"; case filename, status
    }
}
```

---

## 10. macOS Native Features

These are available for free with SwiftUI — implement in Phase 3+.

### Drag and Drop
```swift
// DropZoneView uses .dropDestination(for: URL.self)
// DocumentCardView shows Quick Look via Spacebar:
.focusable()
.onKeyPress(.space) {
    QuickLookPreviewItem(url: documentURL).preview()
    return .handled
}
```

### Quick Look Preview
```swift
import QuickLook

struct QuickLookPreview: NSViewRepresentable {
    let url: URL
    // Uses QLPreviewPanel for native file preview
}
```

### macOS Notifications
```swift
import UserNotifications

func notifyIndexingComplete(filename: String) {
    let content = UNMutableNotificationContent()
    content.title = "Knowraa"
    content.body = "\(filename) is ready to search."
    content.sound = .default
    UNUserNotificationCenter.current()
        .add(UNNotificationRequest(identifier: UUID().uuidString,
                                   content: content, trigger: nil))
}
```

### Menu Bar Commands
```swift
// KnowraaDesktop/App/KnowraaCommands.swift
struct KnowraaCommands: Commands {
    @CommandsBuilder
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Add Documents…") { /* trigger file picker */ }
                .keyboardShortcut("o", modifiers: .command)
        }
        CommandMenu("Chat") {
            Button("New Conversation") { /* clear chat */ }
                .keyboardShortcut("n", modifiers: .command)
        }
    }
}
```

### Keyboard Shortcuts
```
⌘O          Add documents (open file picker)
⌘N          New conversation
⌘W          Close window (quit, since single-window app)
⌘,          Open Settings
Return       Send message
Shift+Return New line in chat input
Space        Quick Look preview of focused document card
Escape       Close source panel
```

### Spotlight Integration (Phase 4)
```swift
// CoreSpotlight — index document names for system search
import CoreSpotlight

func indexForSpotlight(document: KnowraaDocument) {
    let item = CSSearchableItem(
        uniqueIdentifier: document.id,
        domainIdentifier: "com.knowraa.documents",
        attributeSet: {
            let attrs = CSSearchableItemAttributeSet(contentType: .data)
            attrs.title = document.filename
            attrs.contentDescription = "Knowraa document — \(document.chunkCount) indexed chunks"
            return attrs
        }()
    )
    CSSearchableIndex.default().indexSearchableItems([item])
}
```

---

## 11. Data Layer — Python

### SQLite Schema

```sql
CREATE TABLE documents (
    id          TEXT PRIMARY KEY,
    filename    TEXT NOT NULL,
    file_path   TEXT NOT NULL,
    file_size   INTEGER NOT NULL,
    mime_type   TEXT NOT NULL,
    status      TEXT NOT NULL DEFAULT 'pending',
    error_msg   TEXT,
    chunk_count INTEGER DEFAULT 0,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    indexed_at  DATETIME
);

CREATE TABLE conversations (
    id          TEXT PRIMARY KEY,
    title       TEXT,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE messages (
    id              TEXT PRIMARY KEY,
    conversation_id TEXT REFERENCES conversations(id) ON DELETE CASCADE,
    role            TEXT NOT NULL,
    content         TEXT NOT NULL,
    sources_json    TEXT,
    created_at      DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE settings (
    id              INTEGER PRIMARY KEY DEFAULT 1,
    active_model    TEXT DEFAULT 'mlx-community/Qwen2.5-7B-Instruct-4bit',
    chunk_size      INTEGER DEFAULT 512,
    chunk_overlap   INTEGER DEFAULT 64,
    top_k           INTEGER DEFAULT 5,
    max_tokens      INTEGER DEFAULT 1024,
    temperature     REAL DEFAULT 0.1
);
```

### File Storage
```
~/.knowraa/
├── metadata.db
├── config.json
├── chroma_db/                     ChromaDB internal files
├── models/
│   └── mlx-community/
│       └── Qwen2.5-7B-Instruct-4bit/
└── documents/
    └── {doc_id}/
        └── original.{ext}        Never auto-deleted
```

---

## 12. Model Management

```python
SUPPORTED_MODELS = [
    {"id": "mlx-community/Qwen2.5-7B-Instruct-4bit",     "chip": "apple_silicon", "size_gb": 4.2, "label": "Recommended"},
    {"id": "mlx-community/Llama-3.2-3B-Instruct-4bit",    "chip": "apple_silicon", "size_gb": 1.9, "label": "Fast"},
    {"id": "mlx-community/Phi-4-mini-instruct-4bit",       "chip": "apple_silicon", "size_gb": 2.4, "label": None},
    {"id": "mlx-community/Mistral-7B-Instruct-v0.3-4bit",  "chip": "apple_silicon", "size_gb": 4.1, "label": None},
    {"id": "TheBloke/Llama-3.2-3B-Instruct-GGUF",          "chip": "intel_mac",     "size_gb": 2.0, "label": "Intel Mac"},
]
```

Download via `huggingface_hub.snapshot_download()` in a background task, progress streamed via SSE to Swift `DownloadProgressView`.

---

## 13. RAG Pipeline — End to End

```
User: "What are the key findings?"
        │
        ▼
ChatStore.sendMessage() → SSEClient.stream(ChatRequest)
        │
        ▼   POST /chat/stream
Python FastAPI
        │
        ▼
① embed_query(query) → 768-dim vector   (~50ms)
② chromadb.query(vector, n=5)           (~20ms)
③ build_rag_prompt(query, chunks)
④ mlx_lm.stream_generate(...)
        │
        ├──► SSE token "The"     → ChatStore appends to message.content
        ├──► SSE token " key"    → ChatStore appends
        ├──► SSE sources [...]   → ChatStore sets message.sources
        └──► SSE done            → ChatStore marks streaming=false

SwiftUI auto-renders each mutation via @Observable
        │
        ▼
MessageBubbleView streams content character by character
StreamingCursorView blinks while streaming=true
CitationBadges appear after done event
```

**Latency targets on M2 8GB:**
- First token: < 1.5s
- Generation: 30–50 tok/s
- Embed + retrieve: ~70ms total

---

## 14. Xcode Project Configuration

### Info.plist entries
```xml
<!-- Font registration -->
<key>ATSApplicationFontsPath</key>
<string>Fonts</string>

<!-- Network (localhost only) -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>

<!-- Document types for drag-and-drop -->
<key>CFBundleDocumentTypes</key>
<array>
    <dict>
        <key>CFBundleTypeName</key><string>PDF Document</string>
        <key>LSItemContentTypes</key><array><string>com.adobe.pdf</string></array>
    </dict>
</array>

<!-- Minimum macOS version -->
<key>LSMinimumSystemVersion</key>
<string>13.0</string>
```

### Entitlements (`KnowraaDesktop.entitlements`)
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "...">
<plist version="1.0">
<dict>
    <!-- App Sandbox -->
    <key>com.apple.security.app-sandbox</key><true/>

    <!-- Outbound network (localhost sidecar) -->
    <key>com.apple.security.network.client</key><true/>

    <!-- File access -->
    <key>com.apple.security.files.user-selected.read-write</key><true/>
    <key>com.apple.security.files.downloads.read-write</key><true/>

    <!-- Subprocess (sidecar) -->
    <key>com.apple.security.cs.allow-jit</key><true/>
</dict>
</plist>
```

### Sidecar bundling
Place the PyInstaller-built binary at:
```
KnowraaDesktop.app/
└── Contents/
    └── MacOS/
        ├── KnowraaDesktop          ← Swift app binary
        └── knowraa-sidecar         ← Python sidecar binary
```

In Xcode: Add `knowraa-sidecar` as a **Copy Files** build phase targeting `Executables`.

Build script in `sidecar/build_sidecar.sh`:
```bash
#!/bin/bash
cd sidecar
pyinstaller \
  --onefile \
  --name knowraa-sidecar \
  --hidden-import mlx_lm \
  --hidden-import mlx_embedders \
  --hidden-import chromadb \
  main.py

cp dist/knowraa-sidecar ../KnowraaDesktop/Resources/
echo "✓ knowraa-sidecar ready"
```

---

## 15. Error Handling & Edge Cases

| Scenario | SwiftUI Handling |
|---|---|
| Sidecar fails to start | `SidecarErrorView` full-screen overlay with "Restart Knowraa" button |
| Health poll timeout (>30s) | Same `SidecarErrorView` — `AppStore.sidecarStatus = .error(msg)` |
| No model downloaded | `OnboardingView` sheet, `isPresented` = `appStore.showOnboarding` |
| Model OOM | Toast error via `ToastManager.shared.show("Not enough memory. Try a smaller model.", style: .error)` |
| Document parse fails | `KBadge` shows "Error" status; `confirmationDialog` on card shows `error_msg` |
| ChromaDB corruption | Sidecar returns error on `/health`; show "Reset Index" option in Settings |
| Low retrieval confidence (<0.3) | Sidecar prefixes response with "⚠ Low confidence…"; rendered as plain text in `MessageBubbleView` |
| Duplicate filename upload | Sidecar appends `_2`, `_3`; Swift shows both as separate `DocumentCardView` entries |
| SSE disconnect mid-stream | `SSEClient` catches error, yields `.error("Connection lost")`, ChatStore marks message incomplete |
| No documents indexed | `EmptyChatView` shows upload CTA instead of suggestion chips |
| Zero search results | Sidecar returns no chunks; prompt builder signals LLM to respond with "no information" fallback |

---

## 16. Implementation Phases

### Phase 1 — Sidecar + Connectivity (Week 1)
- [ ] Xcode project setup: targets, entitlements, Info.plist
- [ ] `SidecarManager.swift`: spawn process, health polling
- [ ] `APIClient.swift`: all HTTP methods stubbed
- [ ] `SSEClient.swift`: URLSession bytes SSE parser
- [ ] All `@Observable` stores: AppStore, ChatStore, DocumentStore, SettingsStore
- [ ] All Swift `Codable` data models
- [ ] Python sidecar: health, documents upload, ingestion pipeline, ChromaDB
- [ ] Full ingestion working end-to-end (no LLM yet)

### Phase 2 — LLM Integration (Week 2)
- [ ] MLXProvider + LlamaCppProvider in Python
- [ ] `/chat/stream` SSE endpoint
- [ ] `ChatStore.sendMessage()` consuming SSE stream
- [ ] Model download + `/models/load`
- [ ] Full RAG pipeline working in terminal

### Phase 3 — UI Build (Week 3–4)
- [ ] Theme system: KnowraaColors, KnowraaFonts, KnowraaSpacing, KnowraaAnimations, ViewModifiers
- [ ] `KMarkShape` + `KnowraaLogoView` with breathe/pulse animation (build first — it's the signature)
- [ ] `RootView`: NavigationSplitView shell
- [ ] `SidebarView`: nav items, K logo, model status dot
- [ ] `ChatView`: full message thread, auto-scroll
- [ ] `MessageBubbleView`: user + assistant, citation badges, streaming cursor
- [ ] `ChatInputView`: auto-grow TextEditor, send on Return
- [ ] `EmptyChatView`: suggestion chips
- [ ] `SourcePanelView` + `SourceCardView` with slide-in transition
- [ ] `DocumentsView`: drop zone, document grid
- [ ] `DocumentCardView`: status badge, progress, menu
- [ ] `SettingsView`: model section, sliders, segmented controls
- [ ] `OnboardingView`: model selection + download progress
- [ ] `KButton`, `KBadge`, `KSlider`, `KSegmentedControl`, `KToast`, `KSpinner`
- [ ] All empty states

### Phase 4 — Native Features + Distribution (Week 5)
- [ ] macOS Notifications for indexing completion
- [ ] Quick Look preview on document cards (Spacebar)
- [ ] Keyboard shortcuts (⌘O, ⌘N, ⌘,)
- [ ] Menu bar commands (`KnowraaCommands`)
- [ ] PyInstaller sidecar build script
- [ ] Xcode Archive + `.dmg` export
- [ ] Apple Developer ID signing + notarization
- [ ] Sparkle or Squirrel for auto-updates (optional Phase 5)
- [ ] Spotlight indexing (optional Phase 5)

---

## 17. Conventions & Rules

**All agents must follow these without exception.**

1. **Port:** Sidecar always on `127.0.0.1:42001`. Only `APIClient.swift` hardcodes this string. No other Swift file references the port or base URL.

2. **Product name:** Always "Knowraa" — capital K, double-A. Bundle identifier: `com.knowraa.desktop`. Window title: "Knowraa". Never "KnowrAA" or variations.

3. **Storage:** All data under `~/.knowraa/`. Use `FileManager.default.homeDirectoryForCurrentUser` in Swift. Never store paths with `~` literal in SQLite — expand them.

4. **@Observable, not ObservableObject.** All stores use the `@Observable` macro (Swift 5.9+). No `@Published`. No `objectWillChange`. No `ObservableObject` protocol.

5. **async/await everywhere.** No Combine publishers. No completion handlers. All URLSession calls use `async throws`. All store methods are `async`.

6. **No third-party Swift packages.** URLSession, Foundation, SwiftUI, AppKit, UserNotifications, CoreSpotlight — all native. No Alamofire, no Kingfisher, no external dependencies.

7. **Main actor for UI updates.** All `@Observable` store mutations that trigger view updates must happen on `@MainActor`. Mark store mutating methods with `@MainActor` or wrap with `await MainActor.run { }`.

8. **Color tokens only.** Never hardcode hex values in SwiftUI views. Use `Color.knowraaTeal`, `Color.textPrimary`, etc. All colors defined in `KnowraaColors.swift` and `Colors.xcassets`.

9. **Font tokens only.** Never call `Font.system(size: 14)` inline in views. Use `Font.knowraaBodyLg`, `Font.knowraaDisplaySm`, etc. from `KnowraaFonts.swift`.

10. **Spacing constants only.** Never use magic numbers for padding/spacing. Use `KnowraaSpacing.lg`, `KnowraaRadius.md`, etc.

11. **Button style: `.plain`** for all custom-styled buttons. Never use `.bordered` or `.borderedProminent` — they override custom backgrounds.

12. **`.onHover` for hover states.** macOS supports pointer hover. Always implement hover states on interactive cards and buttons using `@State private var isHovered = false` + `.onHover { isHovered = $0 }`.

13. **Sidecar is managed by `SidecarManager.shared`.** No other file spawns processes. `AppDelegate.applicationWillTerminate` calls `SidecarManager.shared.stop()`.

14. **All Codable models use `CodingKeys`.** Python API uses `snake_case`. Swift uses `camelCase`. Always define `CodingKeys` with `snake_case` raw values to bridge them.

15. **Reduced motion respected.** Every animation checks `@Environment(\.accessibilityReduceMotion)`. When `true`, skip `withAnimation` or use instant transitions. Required for App Store compliance.

16. **`@discardableResult` on optional fire-and-forget API calls.** Wrap side-effect-only calls (reindex, model load) so callers don't need `_ =`.

17. **Python temperature default = 0.1.** Never raise the RAG default above 0.3. Document this in Settings UI with the hint label.

18. **ChromaDB collection name = `"knowraa_documents"`.** Never rename. Changing it loses all vector data.

19. **Document originals are never auto-deleted.** `DocumentStore.deleteDocument()` calls `DELETE /documents/{id}` which removes vectors + SQLite record + original file. This is the only deletion path.

20. **Xcode warnings are errors.** Set `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES` in build settings. Ship zero warnings.
