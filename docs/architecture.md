# Breakdex Architecture

> **Manual:** Indexed by the [Breakdex Engineering Manual](manual/index.mdx) →
> [Data Layer](manual/03-data-layer.mdx). This file stays the canonical ERD.

## System context

```mermaid
flowchart TB
    subgraph Client["Flutter client — iOS, Android, Web"]
        UI["Screens + Riverpod machines"]
        SV["SyncService — LWW, cursors, tombstones"]
        DB[("Drift SQLite — CANONICAL")]
        AE["AssetSyncEngine — durable spool"]
        REG["Cloud provider registry"]
    end

    subgraph Records["Metadata plane — SyncBackend"]
        AD["AppwriteSyncBackend"]
        TR["AppwriteTransport"]
        FN[("sync-push / sync-pull / fsrs-derive")]
        TB[("TablesDB — 14 tables, row-scoped")]
        RT[("Realtime")]
    end

    subgraph Blobs["Blob plane — CloudProvider"]
        GD["GDriveProvider"]
        IC["iCloudProvider"]
        S3["S3Provider — SigV4"]
    end

    subgraph Cloud["User-owned storage"]
        GDR[("Google Drive — video bytes")]
        CLD[("iCloud")]
        R2[("R2 / S3 — 8.4 gated")]
    end

    Studio["web-mirror studio — Phase 6, open"]

    UI --> SV --> DB
    SV --> AD --> TR --> FN --> TB
    TB --> RT --> SV
    AE --> REG
    REG --> GD
    REG --> IC
    REG -.->|"comingSoon"| S3
    GD --> GDR
    IC --> CLD
    S3 -.->|"8.4 unticked"| R2
    Studio -->|"same TablesDB"| TB
    Studio -->|"Drive token"| GDR
```

Two disjoint planes cross the wire: **records** carry metadata and Drive pointers through
`SyncBackend`; **bytes** move through `CloudProvider` and land on storage the user owns. Drift
stays canonical on the device. `S3Provider` has real SigV4 I/O but no live endpoint proof, so the
Settings row stays `comingSoon` and task 8.4 stays unticked — the dotted edges are the gates, not
shipped paths.

## Entity Relationship Diagram

```mermaid
erDiagram
    MOVES ||--o| FSRS_CARDS : "1:1 scheduling"
    COMBOS ||--o| FSRS_CARDS : "1:1 scheduling, polymorphic"
    MOVES ||--o{ REVIEWS : "1:N history"
    MOVES }o--|| CATEGORIES : "belongs to"
    COMBOS ||--o{ COMBO_MOVES : "has sequence"
    COMBO_MOVES }o--|| MOVES : "references"
    BATTLE_RESULTS ||--o{ MOVES : "reviews"
    SYNC_LOG ||--o| MOVES : "tracks changes"
    SYNC_LOG ||--o| COMBOS : "tracks changes"
    SYNC_LOG ||--o| REVIEWS : "tracks changes"

    MOVES {
        text id PK
        text name
        text learningState "NEW|LEARNING|MASTERY (legacy)"
        text category
        text videoPath
        datetime createdAt
    }

    FSRS_CARDS {
        text entityId PK
        text entityType PK "move or combo"
        real stability "memory strength"
        real difficulty "item difficulty 0-10"
        datetime due "next review date"
        datetime lastReview
        int reps "consecutive correct"
        int lapses "times forgotten"
        int fsrsState "0=New 1=Learning 2=Review 3=Relearning"
    }

    REVIEWS {
        text id PK
        text rating "AGAIN|HARD|GOOD|EASY"
        text reviewType "MOVE|COMBO|MANUAL"
        datetime reviewedAt
        text moveId FK
    }

    CATEGORIES {
        text name PK
        int colorValue
    }
```

## FSRS State Machine

```mermaid
stateDiagram-v2
    [*] --> New: Card created
    New --> Learning: First review (any rating)
    Learning --> Learning: Again / Hard
    Learning --> Review: Good / Easy (graduated)
    Review --> Review: Good / Easy (interval grows)
    Review --> Relearning: Again (lapsed)
    Relearning --> Relearning: Again / Hard
    Relearning --> Review: Good / Easy (re-graduated)
```

## Two planes: records vs bytes

```mermaid
sequenceDiagram
    actor U as User
    participant S as SyncService
    participant B as AppwriteSyncBackend
    participant F as sync-push / sync-pull
    participant D as Drift SQLite
    participant E as AssetSyncEngine
    participant P as CloudProvider
    participant V as User Drive

    Note over S,B: RECORD PLANE — metadata and pointers only, never bytes
    U->>D: Edit move, combo or deck
    D-->>S: local row + updatedAt + clientOpId
    S->>B: push(upserts, tombstones)
    B->>F: Function execute
    F->>F: server LWW + clientOpId idempotency
    F-->>S: applied
    S->>B: pull(since per-entity cursor)
    B-->>S: SyncDelta + cursor
    S->>D: whole-second LWW merge, no echo

    Note over E,V: BLOB PLANE — bytes only, never metadata
    U->>E: Import video
    E->>E: SyncOperation row + NetworkPolicy gate
    E->>P: upload(localPath, remotePath)
    P->>V: PUT Breakdex / contentHash.mp4
    P-->>E: RemoteAsset etag + size
    E->>D: manifest row: videoPath + contentHash
```

A record holds `videoPath` + `contentHash`, never the video. The two planes meet only at that
pointer, which is why a provider swap touches `CloudProvider` and not `SyncBackend`.

## Data Flow

```mermaid
flowchart TB
    subgraph Presentation["Presentation Layer"]
        PS[MasteryPrescreen]
        FC[FlashcardReviewScreen]
        SS[StatsScreen]
        RD[ReviewDashboard]
    end

    subgraph State["State Layer (Riverpod)"]
        RP[reviewSessionActiveProvider]
        FRP[filteredReviewMovesProvider]
        CMP[categoryMasteryProvider]
        SBP[statsBundleProvider]
        DCP[dueCardCountProvider]
    end

    subgraph Data["Data Layer"]
        FS[FsrsService]
        MR[MoveRepository]
        RR[ReviewRepository]
    end

    subgraph Storage["Storage Layer"]
        DB[(SQLite / Drift)]
        TB[(Appwrite TablesDB)]
    end

    PS --> RP & CMP & DCP
    FC --> FRP & FS
    SS --> SBP
    RD --> FRP

    RP --> FS
    FRP --> MR & FS
    CMP --> FS
    SBP --> RR & FS
    DCP --> FS

    FS --> DB
    MR --> DB
    RR --> DB
    DB <-->|sync via SyncBackend| TB
```

## Sync operation lifecycle

```mermaid
stateDiagram-v2
    [*] --> queued: queueUpload / queueDownload
    queued --> in_progress: AssetSyncEngine picks up
    in_progress --> completed: transfer + verify ok
    in_progress --> failed: error or cancel
    failed --> queued: backoff 5s to 300s
    in_progress --> queued: stale op recovered on launch
    completed --> soft_deleted: tombstone applied
    soft_deleted --> [*]: TombstoneCleaner after 30d
```

The row lifecycle is the durability record, not an in-memory list. A failed transfer is retried
with `min(2^n · 5s, 300s)`; a blob is physically reclaimed only after the 30-day tombstone grace
and a status re-check.

## Review Flow Sequence

```mermaid
sequenceDiagram
    actor User
    participant PS as MasteryPrescreen
    participant FS as FsrsService
    participant FC as FlashcardReview
    participant DB as Database

    User->>PS: Opens Review tab
    PS->>FS: getCategoryMastery()
    FS->>DB: JOIN fsrs_cards + moves
    DB-->>FS: cards with moves
    FS-->>PS: CategoryMastery per category
    PS->>FS: getDueCards()
    FS-->>PS: due count
    PS-->>User: Shows mastery grid + due counts

    User->>PS: Taps "Start" on category
    PS->>FC: Set category filter + sessionActive=true
    FC->>FS: getDueCards(category)
    FS-->>FC: filtered due moves
    FC-->>User: Shows first flashcard

    User->>FC: Rates card (Good)
    FC->>DB: Insert review record
    FC->>FS: processReview(moveId, "GOOD")
    FS->>DB: Update fsrs_cards (new due, stability, difficulty)
    FS-->>FC: next due date
    FC-->>User: Shows next card

    User->>FC: Completes session
    FC->>FC: sessionActive = false
    FC-->>User: Returns to MasteryPrescreen
```
