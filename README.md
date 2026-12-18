# Field Visits — works without signal

A native iOS app for field agents who visit small shops all day. Log a visit,
see today's visits, and trust that nothing is lost when the network drops.
Every visit is saved on the phone first and synced to a server when there is
signal, with automatic retries.

<p>
  <img src="docs/demo.gif" width="260" alt="Recording of the full flow: log a visit, go offline, log another, come back online, then a failing server with retries">
  <img src="docs/screenshots/today-light.png" width="260" alt="Today screen, light mode">
  <img src="docs/screenshots/today-dark.png" width="260" alt="Today screen, dark mode">
</p>

The recording (sped up about 4×) shows the whole flow: log a visit online and
it syncs; turn on *Pretend offline* and a new visit stays **Waiting**; turn it
off and it syncs by itself; set the fake server to fail every time and a visit
shows **Failed** with a retry countdown; let the server recover and press
**Sync now**, and everything ends **Synced**.

## Run it

Needs macOS with Xcode 16 or later and an iPhone simulator (iOS 17+).

```bash
make run
```

This builds the app, boots an iPhone simulator, installs and launches it.
To pick a simulator, pass its UDID: `SIMULATOR_UDID=<udid> make run`.

```bash
make test
```

Runs the Swift Testing suite (20 tests) on a simulator. You can also
`make open` and press ⌘R / ⌘U in Xcode. No third-party dependencies.

## Try the offline flow

1. Tap **Log a visit**, enter a shop, pick an outcome, **Save visit**.
   It appears at once and turns **Synced** about a second later.
2. Touch and hold the sync button (top right) → **Debug panel**.
   Turn on **Pretend offline**. The Today screen shows the *No signal* banner.
3. Log another visit. It stays **Waiting**. Quit and relaunch the app: it's still there.
4. Turn **Pretend offline** off (or relaunch, which resets it). It syncs by itself.
5. In the debug panel set **Random failures** to 100% and log a visit. It shows
   **Failed** with *“Server didn’t answer · retrying in 4s (try 3)”*, counting
   down and retrying on its own. Set failures to 0% and it syncs on the next try,
   or straight away with **Sync now** / pull to refresh.

Turning the Mac's Wi-Fi off works too: the app watches the real network.

## How it works

### Layers (clean architecture)

```
FieldVisits/
├── Domain/           Pure Swift. No SwiftUI, SwiftData or networking.
│   ├── Entities/     Visit, VisitOutcome, SyncInfo, SyncStatus
│   ├── Interfaces/   VisitRepository, VisitUploading, ConnectivityProviding, DateProviding
│   └── UseCases/     LogVisit, FetchTodayVisits, SyncEngine, RetryPolicy
├── Data/             Implements the domain interfaces.
│   ├── Persistence/  SwiftData store (VisitRecord + SwiftDataVisitRepository)
│   ├── Remote/       StubVisitAPI, the fake endpoint
│   └── Connectivity/ NWPathMonitor wrapper with a debug "force offline"
├── Presentation/     SwiftUI views + @Observable view models
│   ├── Today/  LogVisit/  Debug/  DesignSystem/
└── App/              Composition root (AppContainer), SyncCoordinator, @main
```

Dependencies point inwards: Presentation and Data depend on Domain, never the
other way round. `AppContainer` is the only place that picks concrete types,
so tests swap in fakes for the repository, uploader, network and clock.

### Sync: an outbox on every visit

Each visit carries its own sync fields: `status`, `attemptCount`,
`nextAttemptAt`, `lastError`.

| Status    | Meaning |
|-----------|---------|
| `pending` | Saved on the phone, not sent yet (shown as **Waiting**). |
| `syncing` | Upload in flight. |
| `synced`  | Server confirmed. Final. |
| `failed`  | Last try failed; retried automatically at `nextAttemptAt`. |

- **Save first, sync later.** Saving never touches the network; the form
  closes at once, with or without signal.
- **`SyncEngine` (actor)** uploads due visits one at a time and writes each
  result to disk before moving on. One failure doesn't block the rest. Calls
  that arrive mid-sync are folded into one extra pass, so nothing is missed.
- **Backoff:** 2s, 4s, 8s … capped at 5 minutes, with ±20% jitter.
  "Sync now" and pull to refresh skip the wait.
- **No duplicates:** the visit's UUID is made on the phone and sent as the
  idempotency key; the stub server stores by id, so a retried upload is a no-op.
- **Crash safety:** a visit left in `syncing` (app killed mid-upload) is put
  back to `pending` on the next launch.
- **`SyncCoordinator`** decides *when* to sync: launch, network coming back,
  app returning to the foreground, after a save, pull to refresh, and a timer
  for the next scheduled retry.
- Visits from earlier days that never synced are counted on the Today screen,
  so unsent work is never hidden.

### The fake endpoint

`StubVisitAPI` lives in the app: 1.2 s latency, 30% random failures by
default, both adjustable in the debug panel (debug builds only). Swapping in a
real server means writing one type that conforms to `VisitUploading`.

## Tests

Swift Testing, in `FieldVisitsTests/`:

- **Sync engine:** pending → synced; failure → failed with 2s backoff; retries
  with growing backoff until success, always with the same id; nothing sent
  offline; one failure doesn't block others; crash recovery; manual sync skips
  the backoff.
- **Retry policy:** delays and cap (parameterised), jitter bounds.
- **Use cases:** trimming and validation; today's list and older unsynced count.
- **SwiftData repository:** visits survive reopening the store (an app
  restart); updates and outbox ordering.
- **Stub server / connectivity:** idempotent by id; failure rate; force offline.
- **View models:** summary text, save flow, retry countdown wording.

I also ran the app on the iOS simulator and walked through each step under
“Try the offline flow”, in light and dark mode.

## Design

The screens follow a small design made first: Today (online and no signal),
Log a visit, the four sync states, an empty day and the debug panel, each in
light and dark.

## What I'd do next

- **Background sync** with `BGTaskScheduler` (`BGAppRefreshTask`), so waiting
  visits go out even if the app isn't opened again when signal returns.
- A **real API client** (`URLSession`) behind `VisitUploading`, sending the
  visit id as an `Idempotency-Key` header, and telling apart errors worth
  retrying (timeouts, 5xx) from ones that aren't (4xx) so the latter stop
  retrying and ask the agent to fix the visit.
- **Shop photo** (the optional stretch): save the image file on the phone and
  upload it as its own step after the visit syncs.
- Edit and delete a visit before it syncs; a history view for past days.
- A UI test for the offline flow.

## One thing I'd change

Sync state lives as fields on each visit. That keeps it simple and was right
for one kind of record, but it ties "what was logged" to "how it travels".
With photos, edits or deletes, I'd move to a separate **outbox table of
operations** (create, update, upload photo…), each with its own retry state,
so the sync engine handles any change the same way and the visit model stays
clean.

## Where I stopped

All of the core is done. Of the stretches, the sync and retry tests and the
screen recording (top of this page) are done; the shop photo is not.

## Working conventions

- `main` only receives merges. Each piece of work gets a branch:
  `chore/…`, `feat/…`, `test/…`, `docs/…`, merged with `--no-ff` so each
  branch reads as one pull request in the history.
- Commits follow [Conventional Commits](https://www.conventionalcommits.org)
  (`feat(sync): …`, `test(domain): …`).
- `.github/pull_request_template.md` sets out what each PR should say and how it
  was checked.

```bash
git log --oneline --graph
```
