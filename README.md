# Knowraa Desktop

**Your documents. Your intelligence. Your machine.**

Knowraa Desktop is a native macOS application for **local RAG** (Retrieval-Augmented Generation). Upload your documents, ask questions in natural language, and receive answers grounded in your own files — generated entirely on-device. No cloud. No telemetry. Your data never leaves your Mac.

---

## Table of Contents

- [Why Knowraa?](#why-knowraa)
- [Key Features](#key-features)
- [System Requirements](#system-requirements)
- [User Guide](#user-guide)
  - [Installation](#installation)
  - [First Launch & Onboarding](#first-launch--onboarding)
  - [Uploading Documents](#uploading-documents)
  - [Asking Questions](#asking-questions)
  - [Viewing Sources](#viewing-sources)
  - [Filtering by Document](#filtering-by-document)
  - [Settings](#settings)
  - [Keyboard Shortcuts](#keyboard-shortcuts)
- [Architecture](#architecture)
  - [High-Level Overview](#high-level-overview)
  - [RAG Pipeline](#rag-pipeline)
  - [Data Storage](#data-storage)
  - [Repository Structure](#repository-structure)
- [Development](#development)
  - [Prerequisites](#prerequisites)
  - [Running the Sidecar in Dev Mode](#running-the-sidecar-in-dev-mode)
  - [Building the Xcode App](#building-the-xcode-app)
  - [Building the Sidecar Binary](#building-the-sidecar-binary)
- [Distribution](#distribution)
- [Troubleshooting](#troubleshooting)
- [Privacy](#privacy)
- [Further Reading](#further-reading)

---

## Why Knowraa?

| Benefit | What it means for you |
|---------|----------------------|
| **100% local** | Documents, embeddings, and AI inference all run on your Mac. Nothing is sent to external servers after the initial model download. |
| **Private by design** | No accounts, no analytics, no telemetry. Your files stay in `~/.knowraa/`. |
| **Grounded answers** | Responses are built from your uploaded documents with inline citations and a source panel showing the exact chunks used. |
| **Native macOS experience** | Built with SwiftUI — fast, lightweight, and integrated with macOS (drag & drop, Finder, Dark Mode, VoiceOver). |
| **Apple Silicon optimized** | MLX inference on M-series Macs delivers strong performance with quantized models. Intel Macs are supported via llama.cpp. |
| **No subscription** | One-time download. Use your own hardware, your own data, your own models. |

---

## Key Features

- **Document ingestion** — Upload PDF, DOCX, TXT, and Markdown files via drag & drop or file picker
- **Semantic search** — Vector embeddings (nomic-embed-text) stored in ChromaDB for fast retrieval
- **Reranking** — BGE reranker improves relevance before context is sent to the LLM
- **Streaming chat** — Real-time token streaming with markdown rendering and citation badges
- **Source panel** — Inspect the document chunks and relevance scores behind each answer
- **Document scoping** — Filter chat to specific documents or search across your entire library
- **Model management** — Choose from multiple local LLMs; download and switch models from Settings
- **Command palette** — Quick access to common actions via `⌘K`

---

## System Requirements

| Component | Requirement |
|-----------|-------------|
| **OS** | macOS 14.0 or later |
| **Chip** | Apple Silicon (M1/M2/M3/M4) recommended; Intel Mac supported with GGUF models |
| **RAM** | 8 GB minimum (16 GB recommended for 7B models) |
| **Disk** | ~5–10 GB free for models + space for your document index |
| **Network** | Required only for initial model and embedding downloads |

**Supported models (Apple Silicon):**

| Model | Size | Min RAM | Notes |
|-------|------|---------|-------|
| Qwen2.5 7B Instruct 4-bit | ~4.2 GB | 16 GB | Recommended default |
| Gemma 4 E4B Instruct 4-bit | ~5.2 GB | 16 GB | Fast |
| Phi-4 Mini Instruct 4-bit | ~2.4 GB | 8 GB | Compact |
| Mistral 7B Instruct v0.3 4-bit | ~4.1 GB | 16 GB | General purpose |
| Ornith 1.0 9B | ~5.0 GB | 16 GB | Efficient 9B model |
| Llama 3.2 3B Instruct | ~1.8 GB | 8 GB | Lightweight |

**Intel Mac:** Gemma 4 E4B Instruct GGUF (~5.4 GB, 16 GB RAM recommended)

---

## User Guide

### Installation

1. Download the latest `Knowraa-x.x.x.dmg` from the release page (or build from source — see [Development](#development)).
2. Open the DMG and drag **Knowraa Desktop** to your Applications folder.
3. Launch Knowraa from Applications. On first launch, macOS may prompt you to confirm the app is from a verified developer.

### First Launch & Onboarding

When you open Knowraa for the first time:

1. **Welcome screen** — Knowraa presents a model selection sheet. All models run locally; nothing leaves your Mac.
2. **Choose a model** — Select a model suited to your Mac's RAM. Models marked **Recommended** (Qwen2.5 7B) offer the best balance of quality and speed on Apple Silicon.
3. **Download** — The model downloads from Hugging Face. Progress appears in the download panel at the top right. This is a one-time download per model.
4. **Get started** — Once the model is ready, the onboarding sheet closes and you can begin uploading documents.

You can skip onboarding and configure a model later in **Settings → Model**.

### Uploading Documents

Knowraa supports **PDF**, **DOCX**, **TXT**, and **Markdown** files.

**Three ways to add documents:**

1. **Documents tab** — Click **Add Documents** or drag files onto the drop zone.
2. **Menu bar** — **File → Add Documents…** (`⌘O`)
3. **Chat empty state** — Click **Add Documents** when no indexed files exist yet.

**What happens after upload:**

1. The file is copied to `~/.knowraa/documents/`
2. The sidecar parses the document (text extraction per page/section)
3. Content is split into chunks and embedded
4. Embeddings are stored in the ChromaDB vector index
5. The document card shows status: **Indexing** → **Indexed** (or **Error** if something went wrong)

Wait until a document shows **Indexed** before asking questions about it.

### Asking Questions

1. Open the **Chat** tab (default view).
2. Type your question in the input field at the bottom and press **Return** or click **Send**.
3. Knowraa retrieves relevant chunks from your documents, reranks them, and streams an answer from the local LLM.
4. The animated **K** logo in the sidebar pulses while the model is generating.

**Tips:**

- Use natural language: *"What are the key findings in the Q3 report?"*
- Try the suggestion chips on the empty chat screen: *Summarise the main points*, *What are the key findings?*, *List any action items*
- Start a fresh conversation with **New Chat** or `⌘N`

### Viewing Sources

Every answer is grounded in your documents. To see which passages were used:

1. Tap a **citation badge** `[1]`, `[2]`, etc. inline in the assistant message, or
2. Open the **Sources** panel on the right side of the chat.

The source panel shows:

- Document filename and page number (for PDFs)
- The exact text chunk retrieved
- Relevance score

Press **Escape** or click the close button to dismiss the source panel.

### Filtering by Document

By default, chat searches **all indexed documents**. To scope a question:

1. Click the **All documents ▾** filter in the chat header.
2. Select one or more specific documents.
3. Ask your question — retrieval is limited to the selected files.

Select **All documents** again to search the full library.

### Settings

Open **Settings** from the sidebar to manage:

| Section | Description |
|---------|-------------|
| **Model** | View the active model, download alternatives, and switch models. Changing models requires a download if not already cached. |
| **Storage** | Open `~/.knowraa/chroma_db` (vector index) or `~/.knowraa/documents` (uploaded files) in Finder. |
| **Danger Zone** | **Reset Index** — permanently deletes the vector index. Uploaded files are kept; documents will need to be re-indexed. |

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `⌘N` | New chat |
| `⌘O` | Add documents |
| `⌘K` | Open command palette |
| `Return` | Send message (in chat input) |
| `Escape` | Close source panel |

---

## Architecture

### High-Level Overview

Knowraa Desktop uses a **native SwiftUI frontend** paired with a **Python FastAPI sidecar** that handles document processing, embeddings, vector search, and LLM inference. The sidecar runs as a local subprocess and communicates over HTTP on `localhost:42001`.

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Knowraa Desktop.app (macOS)                       │
│                                                                      │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │                      SwiftUI Layer                             │  │
│  │   RootView → ChatView · DocumentsView · SettingsView           │  │
│  │              SourcePanelView · OnboardingView                  │  │
│  └────────────────────────────┬──────────────────────────────────┘  │
│                               │                                      │
│  ┌────────────────────────────▼──────────────────────────────────┐  │
│  │                   @Observable Stores                           │  │
│  │   AppStore · ChatStore · DocumentStore · ModelDownloadStore    │  │
│  └────────────────────────────┬──────────────────────────────────┘  │
│                               │                                      │
│  ┌────────────────────────────▼──────────────────────────────────┐  │
│  │                    Service Layer                               │  │
│  │   SidecarManager · APIClient · SSEClient                       │  │
│  └────────────────────────────┬──────────────────────────────────┘  │
│                               │ URLSession (localhost:42001)         │
│  ┌────────────────────────────▼──────────────────────────────────┐  │
│  │              Python FastAPI Sidecar (subprocess)               │  │
│  │                                                                │  │
│  │   Ingestion → Embedding → ChromaDB                             │  │
│  │   Retrieval → Reranker → Prompt Builder → MLX LLM → SSE stream  │  │
│  └────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

**Tech stack:**

| Layer | Technology |
|-------|------------|
| UI | Swift 5.9+, SwiftUI, Observation (`@Observable`) |
| HTTP / SSE | URLSession (no third-party Swift dependencies) |
| Backend | Python 3.12, FastAPI, Uvicorn |
| LLM (Apple Silicon) | MLX (`mlx-lm`) |
| LLM (Intel Mac) | llama.cpp (`llama-cpp-python`) |
| Embeddings | `mlx-embedders` (Apple Silicon) / `sentence-transformers` (Intel) |
| Vector store | ChromaDB (cosine similarity, HNSW) |
| Reranker | BAAI/bge-reranker-v2-m3 |
| Metadata | SQLite via SQLAlchemy + aiosqlite |
| Packaging | PyInstaller (sidecar binary bundled in app) |

### RAG Pipeline

End-to-end flow when you ask a question:

```
User query
    │
    ▼
Embed query (nomic-embed-text-v1.5)
    │
    ▼
Vector search in ChromaDB (top 40 candidates)
    │
    ▼
Rerank with BGE reranker (top 6 chunks)
    │
    ▼
Build RAG prompt with retrieved context
    │
    ▼
Stream tokens from local LLM (MLX / llama.cpp)
    │
    ▼
Return answer + source citations via SSE
```

**Ingestion pipeline** (when you upload a document):

```
Upload file → Parse (PDF/DOCX/TXT/MD) → Chunk (512 tokens, 80 overlap)
    → Embed each chunk → Store in ChromaDB + SQLite metadata
```

### Data Storage

All application data is stored locally under `~/.knowraa/`:

| Path | Contents |
|------|----------|
| `~/.knowraa/documents/` | Original uploaded files (by document ID) |
| `~/.knowraa/chroma_db/` | ChromaDB vector index |
| `~/.knowraa/models/` | Downloaded Hugging Face models |
| `~/.knowraa/metadata.db` | Document metadata, chat history, settings |

### Repository Structure

```
Knowraa-Native/
├── KnowraaDesktop/                  # SwiftUI macOS app
│   ├── KnowraaDesktop.xcodeproj/
│   └── KnowraaDesktop/
│       ├── App/                     # Entry point, commands, delegates
│       ├── Theme/                   # Colors, fonts, spacing, modifiers
│       ├── Views/                   # Chat, Documents, Settings, Onboarding
│       ├── Stores/                  # @Observable state (App, Chat, Documents)
│       ├── Services/                # SidecarManager, APIClient, SSEClient
│       ├── Models/                  # Codable data types
│       └── Resources/               # Assets, fonts, sidecar binary
│
├── sidecar/                         # Python FastAPI backend
│   ├── main.py                      # App entry, lifespan, router registration
│   ├── config.py                    # Paths, RAG tuning defaults
│   ├── routers/                     # health, documents, chat, models, settings
│   ├── services/                    # ingestion, embedding, retrieval, LLM
│   ├── parsers/                     # PDF, DOCX, text parsers
│   ├── requirements.txt             # Intel Mac dependencies
│   ├── requirements-apple-silicon.txt
│   ├── dev.sh                       # Development server
│   └── build_sidecar.sh             # PyInstaller build script
│
├── scripts/
│   └── generate_icons.sh            # App icon generation
│
├── SPEC-SwiftUI.md                  # Full implementation specification
├── DISTRIBUTION.md                  # Signing, notarization, DMG packaging
└── README.md                        # This file
```

---

## Development

### Prerequisites

- **Xcode 15+** with macOS SDK
- **Python 3.12+**
- **Apple Silicon Mac** (recommended for MLX development)

### Running the Sidecar in Dev Mode

For active Python development without rebuilding the PyInstaller binary:

```bash
cd sidecar
./dev.sh --install    # First time: create venv and install dependencies
./dev.sh              # Start sidecar with hot reload on port 42001
```

Environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `SIDECAR_HOST` | `127.0.0.1` | Bind address |
| `SIDECAR_PORT` | `42001` | Listen port |
| `DEBUG_MODE` | `true` | Enable `/debug` routes |
| `VENV_DIR` | `sidecar/.venv` | Virtualenv path |

Then run the Swift app from Xcode. `SidecarManager` detects an already-running sidecar on port 42001 and connects to it instead of spawning a new process.

### Building the Xcode App

```bash
# 1. Build the sidecar binary (required before archiving)
./sidecar/build_sidecar.sh

# 2. Open in Xcode
open KnowraaDesktop/KnowraaDesktop.xcodeproj

# 3. Select scheme KnowraaDesktop, destination Any Mac, then Run (⌘R)
```

Or from the command line:

```bash
cd KnowraaDesktop
xcodebuild build \
  -scheme KnowraaDesktop \
  -configuration Debug \
  -derivedDataPath ../build/DerivedData
```

### Building the Sidecar Binary

The production app bundles a standalone `knowraa-sidecar` executable built with PyInstaller:

```bash
./sidecar/build_sidecar.sh
```

This produces `KnowraaDesktop/Resources/knowraa-sidecar`. In Xcode, ensure the **Copy Files** build phase includes this binary with destination **Executables**.

---

## Distribution

For packaging Knowraa Desktop for distribution outside the Mac App Store — Developer ID signing, notarization, and DMG creation — see **[DISTRIBUTION.md](DISTRIBUTION.md)**.

---

## Troubleshooting

### Sidecar failed to start

- Ensure `knowraa-sidecar` exists at `KnowraaDesktop/Resources/knowraa-sidecar`. Run `./sidecar/build_sidecar.sh` if missing.
- Check that port `42001` is not in use by another process.
- For development, run `./sidecar/dev.sh` manually and check terminal output for errors.

### Model download stuck or failed

- Verify you have a stable internet connection (downloads come from Hugging Face).
- Ensure sufficient disk space in `~/.knowraa/models/`.
- Try a smaller model (e.g. Phi-4 Mini or Llama 3.2 3B) if RAM is limited.

### Answers say "not enough information"

- Confirm documents show **Indexed** status in the Documents tab.
- Check the document filter — you may have scoped chat to documents that don't contain relevant content.
- Try rephrasing your question or uploading additional source material.

### Slow generation

- Larger models (7B–9B) require more RAM and are slower on 8 GB machines.
- Close other memory-intensive applications.
- Switch to a smaller model in Settings (Phi-4 Mini or Llama 3.2 3B).

### Reset everything

1. Quit Knowraa Desktop.
2. Delete `~/.knowraa/` (removes documents, index, models, and settings).
3. Relaunch and complete onboarding again.

---

## Privacy

- **No cloud inference** — After model download, all processing is on-device.
- **No telemetry** — ChromaDB telemetry is disabled. Knowraa does not collect usage data.
- **No accounts** — No sign-up, login, or external authentication.
- **Localhost only** — The sidecar binds to `127.0.0.1:42001` and is not accessible from other machines.
- **Your files, your disk** — Documents and indexes live in `~/.knowraa/` under your user account.

---

## Further Reading

| Document | Description |
|----------|-------------|
| [SPEC-SwiftUI.md](SPEC-SwiftUI.md) | Complete implementation specification — architecture, UI patterns, API contracts, data models |
| [DISTRIBUTION.md](DISTRIBUTION.md) | Release packaging — signing, notarization, DMG creation |

---

<p align="center">
  <strong>Knowraa</strong> — Your documents. Your intelligence. Your machine.
</p>
