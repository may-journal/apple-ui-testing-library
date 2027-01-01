# User Journey

## Legend

```mermaid
flowchart TB
    subgraph types["Node types"]
        persona((1 Persona)):::persona
        screen[2 Screen]:::screen
        action(3 Action):::action
        system[(4 System)]:::system
    end

    classDef persona fill:#eef2ff,stroke:#6366f1,color:#312e81,stroke-width:2px
    classDef screen fill:#f8fafc,stroke:#64748b,color:#1e293b,stroke-width:2px
    classDef action fill:#fff7ed,stroke:#f97316,color:#9a3412,stroke-width:2px
    classDef system fill:#ecfdf5,stroke:#10b981,color:#064e3b,stroke-width:2px
```

Numbers match the callout table.

| #   | Description | Why                                      |
| --- | ----------- | ---------------------------------------- |
| 1   | Persona     | A person the system context declares.    |
| 2   | Screen      | What the person sees.                    |
| 3   | Action      | What the person does.                    |
| 4   | System      | What the product does in reply.          |

## Journey

A developer writes one test as a person's steps. A hosted test renders the app root, then a `User` looks and acts until the test's claim holds. A system test launches the app instead and drives Siri or the share sheet, or opens one of Apple's own apps. Each step waits on a condition, and any failure names the test's line ([03-components.md](03-components.md)).

Each step's label ends with the requirement docs it fulfils, by ID.

```mermaid
flowchart TB
    dev((1 Developer)):::persona
    render(2 Render the root<br/>Req 0001):::action
    canary[(3 Tree read?<br/>Req 0005)]:::system
    empty[4 Fails: automation off<br/>Req 0005]:::screen
    find(5 Find by role and label<br/>Req 0002):::action
    match[(6 How many match?<br/>Req 0002)]:::system
    missing[7 Fails with the screen report<br/>Req 0005]:::screen
    act(8 Tap, hold, scroll, go back, type, press keys, clear, swipe, drag, adjust, hover, pinch<br/>Req 0003, 0006, 0009, 0011, 0012, 0013, 0014, 0017):::action
    settle[(9 Wait until settled<br/>Req 0004)]:::system
    sees(10 Sees the result<br/>Req 0004, 0006, 0010):::action
    close(11 Close the screen<br/>Req 0001):::action
    passes[12 Passes<br/>Req 0005]:::screen
    moment(20 Name a moment<br/>Req 0015, 0016, 0018, 0019):::action
    picture[21 Picture and its file<br/>Req 0015, 0016, 0018, 0019]:::screen
    launch(13 Launch the app on a simulator<br/>Req 0008):::action
    tap(14 Find, scroll and tap in the app<br/>Req 0005, 0006, 0008):::action
    apple(22 Open Photos or Reminders on samples<br/>Req 0019):::action
    siri(15 Ask Siri<br/>Req 0007):::action
    answer[(16 Answer verified?<br/>Req 0007)]:::system
    share(17 Share through the sheet<br/>Req 0008):::action
    delivery[(18 Delivery matches?<br/>Req 0008)]:::system
    sysFails[19 Fails with line and evidence<br/>Req 0005, 0007, 0008, 0019]:::screen

    dev --> render
    render --> find
    find --> match
    match -->|one| act
    match -->|none or many| missing
    act --> settle
    settle --> sees
    sees --> find
    sees --> close
    sees -->|capture run| moment
    moment --> picture
    picture --> find
    picture --> tap
    close --> canary
    canary -->|nothing| empty
    canary -->|elements| passes
    dev --> launch
    launch --> tap
    launch --> siri
    dev --> apple
    apple --> tap
    tap -->|capture run| moment
    tap -->|absent or disabled| sysFails
    tap --> share
    share -->|cancel| tap
    share --> delivery
    delivery -->|yes| passes
    delivery -->|no| sysFails
    siri --> answer
    answer -->|yes| passes
    answer -->|no| sysFails

    classDef persona fill:#eef2ff,stroke:#6366f1,color:#312e81,stroke-width:2px
    classDef screen fill:#f8fafc,stroke:#64748b,color:#1e293b,stroke-width:2px
    classDef action fill:#fff7ed,stroke:#f97316,color:#9a3412,stroke-width:2px
    classDef system fill:#ecfdf5,stroke:#10b981,color:#064e3b,stroke-width:2px
```

Numbers match the callout table. See [03-components.md](03-components.md) and [04-code.md](04-code.md).

| #   | Description | Type | Why |
| --- | ----------- | ---- | --- |
| 1   | Developer: Writes a test in a consumer target. | Persona | The one actor of this journey. |
| 2   | Render the root: `Screen.render` draws the app's real root in a fixed-size key window of the iOS or Mac host. | Action | The app's own composition runs ([ADR 0006](https://github.com/may-journal/apple-ui-testing-library/issues/127)). |
| 3   | Tree read?: At teardown the canary asks whether any read found elements. | System | Catches an empty tree on every test ([ADR 0004](https://github.com/may-journal/apple-ui-testing-library/issues/125)). |
| 4   | Fails: automation off: The test fails saying VoiceOver read nothing. | Screen | A silent pass would prove nothing. |
| 5   | Find by role and label: A query resolves against the current tree. | Action | Role and label first ([ADR 0002](https://github.com/may-journal/apple-ui-testing-library/issues/123)). |
| 6   | How many match?: One, none, or many, polled up to the deadline. | System | An ambiguous match is a failure, as in Testing Library. |
| 7   | Fails with the screen report: Names the query, then lists what is on and off screen. | Screen | The fix starts from what a person hears. |
| 8   | Tap, hold, scroll, go back, type, press keys, clear, swipe, drag, adjust, hover, pinch: Acts through activation, custom actions, scrolling, escape, the keyboard and its keys, the clipboard, or pointer or touch events made in process. A disabled control fails the act, and so does a scroll when nothing on the settled screen scrolls. | Action | VoiceOver's own entry points ([ADR 0007](https://github.com/may-journal/apple-ui-testing-library/issues/128)). |
| 9   | Wait until settled: Lets the main run loop go idle twice, then reads once, with animations off. | System | No sleeps ([ADR 0003](https://github.com/may-journal/apple-ui-testing-library/issues/124)). |
| 10  | Sees the result: Waits until the expected element shows, or stays gone, and reads its enabled state. It can also watch for a set time, time stalls, or find the share sheet. | Action | The claim is about the screen. |
| 11  | Close the screen: Hides the window and releases the root. | Action | The next test gets a fresh window ([ADR 0005](https://github.com/may-journal/apple-ui-testing-library/issues/126)). |
| 12  | Passes: The test ends green once its tree was read, or once the system check holds. | Screen | Only a test that read the screen proves anything. |
| 13  | Launch the app on a simulator: A `SystemSession` launches the app from a UI-test target, run by `make requirements-e2e`. | Action | System UI runs outside the app's process ([ADR 0009](https://github.com/may-journal/apple-ui-testing-library/issues/130)). |
| 14  | Find, scroll and tap in the app: The session waits for one match, scrolls to it, and taps it. | Action | The same queries and failures as hosted tests. |
| 15  | Ask Siri: Submits a phrase and captures the visible transcript. | Action | Siri answers outside the app ([ADR 0008](https://github.com/may-journal/apple-ui-testing-library/issues/129)). |
| 16  | Answer verified?: Checks the expected answer and forbidden text in a verified answer. | System | Unverified text stays indeterminate. |
| 17  | Share through the sheet: Picks the local destination in the real share sheet, or cancels. | Action | No message reaches a contact. |
| 18  | Delivery matches?: Checks the received message and the image's visible text with Vision. | System | Only received bytes prove what was shared. |
| 19  | Fails with line and evidence: Names the test's line, with the screen, the transcript, or the received items. | Screen | The fix starts from what the system showed. |
| 20  | Name a moment: `moment("open")`, on a shutter or a system session, waits until the screen is still, then asks the capture script for a picture. A normal run passes it by. | Action | Marketing shows only what a test proved. |
| 21  | Picture and its file: The picture, what the test did since the last one, and where each named part sits. | Screen | Nobody measures pixels or logs taps. |
| 22  | Open Photos or Reminders on samples: `SystemSession.photos` or `.reminders` loads the test's photos or lists on a simulator, then opens the app past its welcome. | Action | The same task over the same samples makes a fair comparison. |
