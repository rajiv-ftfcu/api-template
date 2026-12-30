# SubmitPmt flow diagrams (Mermaid source)

These are editable versions of the diagrams in `APIPOD-11556_SubmitPmt_Peer_Review.pptx`. Diagram IDs and arrow numbers match the slides, so S3.4 is the same step in both. All of them come from reading version 1.1.393 of the code; nothing was run.

**How to edit**

- GitHub shows the diagrams when you open this file.
- To change one, copy its block into <https://mermaid.live>. The diagrams describe internal payment flows, so check your company policy before pasting them into a public site. The VS Code extension "Markdown Preview Mermaid Support" works locally instead.
- Editing this file does not update the PowerPoint.

**How to read the sequence diagrams**

| Style | Meaning |
| --- | --- |
| Solid line, filled arrow | Call to a system |
| Dotted line, filled arrow | Reply or response to the caller |
| Solid line, open arrow | Runs in the background (async) |
| Green area | Success branch |
| Red area | Error or rejection branch |
| Note starting with `ref` | Continues on another diagram |

Mermaid cannot color single arrows in a sequence diagram, so the deck's arrow colors appear here as line styles and shaded areas.

**Contents**

| ID | Diagram | Slide |
| --- | --- | --- |
| E2E | End-to-end flow | 11 |
| PF | Process flow | 12 |
| S1 to S7 | Sequence diagrams by business function | 14 to 20 |
| EH1, EH2 | Error handling, today and proposed | 21, 22 |
| ST | Implementation steps | 28 |

## E2E: End-to-end flow

Deck slide 11. Steps show the typical order for a new payment.

```mermaid
flowchart LR
    OB["Online banking<br/>(API caller)"]
    TN["Token status notification<br/>(recipient enrolls later)"]
    API["<b>SubmitPmt</b><br/>ft-p2p-process-api<br/>Check, route, pay, notify"]
    FT["FTCXC data service<br/>Payment, hold and limit records"]
    CLX["CLX / EWS<br/>Zelle network"]
    PAPI["Online Banking PAPI<br/>EFMS fraud decision"]
    DNA["DNA via Utility API<br/>Core banking"]
    DB["DNA database<br/>System post date, retry only"]
    MSG["Email / Twilio<br/>Member message"]

    OB <-->|"1 Submit payment<br/>9 Response"| API
    API -->|"2 Check and save payment"| FT
    API -->|"3 Validate recipient"| CLX
    API -->|"4 Fraud check"| PAPI
    API -->|"5 Hold or debit money"| DNA
    API -->|"6 Send payment"| CLX
    API -->|"7 Get post date"| DB
    API -.->|"8 Notify member"| MSG
    TN -.->|"A Existing payment"| API

    classDef api fill:#0F3D3E,stroke:#0F3D3E,color:#FFFFFF
    classDef sys fill:#EEF4F3,stroke:#0F3D3E,color:#1B2A2F
    class API api
    class OB,TN,FT,CLX,PAPI,DNA,DB,MSG sys
    linkStyle 0,1,2,3,4,5 stroke:#1F5FA8,stroke-width:2px
    linkStyle 6 stroke:#B3261E,stroke-width:2px
    linkStyle 7,8 stroke:#5F6B70,stroke-width:2px
```

Blue is a call, red is an error path, and dashed grey runs in the background.

## PF: Process flow

Deck slide 12. New payments only. Existing payments skip the first two checks, then follow S6 or S7.

```mermaid
flowchart TD
    START((Start)) -->|1| C1{"Payment in<br/>progress? [S1]"}
    C1 -->|"2 No"| C2{"Duplicate?<br/>[S1]"}
    C2 -->|"3 No"| C3{"Memo valid?<br/>[S1]"}
    C3 -->|"4 Yes"| C4{"Recipient valid?<br/>[S2]"}
    C4 -->|"5 Yes"| C5{"Fraud decline?<br/>[S2]"}
    C5 -->|"6 No"| TYPE{"Recipient type?"}

    C1 -->|Yes| R1["Reject: system-error"]
    C2 -->|Yes| R2["Save as failed: Duplicate"]
    C3 -->|No| R3["Reject: Invalid Memo"]
    C4 -->|No| R4["Reject: CLX error code"]
    C5 -->|Yes| R5["Save as failed: Declined"]

    TYPE -->|7a| RT["RealTime<br/>Hold money, send [S3]"]
    TYPE -->|7b| SD["Standard<br/>Send, debit money [S4]"]
    TYPE -->|7c| UK["Unknown<br/>Hold money, save pending [S5]"]
    TYPE -->|7d| RS["Restricted<br/>Reject [S2]"]

    RT & SD & UK & RS --> DONE["8 Reset the count, return the response<br/>Unexpected error at any step: see EH1"]
    R1 & R2 & R3 & R4 & R5 --> DONE
    DONE --> FIN(((End)))

    classDef decision fill:#EEF4F3,stroke:#0F3D3E,color:#1B2A2F
    classDef reject fill:#FFFFFF,stroke:#B3261E,color:#1B2A2F
    classDef pay fill:#FFFFFF,stroke:#1F5FA8,color:#1B2A2F
    class C1,C2,C3,C4,C5,TYPE decision
    class R1,R2,R3,R4,R5,RS reject
    class RT,SD,UK pay
```

## S1: Entry checks: stop bad payments early

Deck slide 14. Discuss: the count is also reset when it blocks a payment (1031 to 1033).

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant CLX as CLX / EWS
    Caller->>API: S1.1 Submit payment
    API->>FTCXC: S1.2 Check count, duplicate
    FTCXC-->>API: S1.3 Allowed? Duplicate?
    API-)FTCXC: S1.4 Update recipient
    API->>FTCXC: S1.5 Get customer
    API->>FTCXC: S1.6 Validate memo
    alt All checks pass
        rect rgb(226, 243, 230)
            Note over API,CLX: S1.7 ref S2 - All checks pass, continue
        end
    else If a check fails
        rect rgb(251, 230, 228)
            API->>CLX: S1.8 Duplicate only: validate recipient, then save as failed
            API->>FTCXC: S1.9 Reset count
            API-->>Caller: S1.10 Error: true + code
        end
    end
    Note over API,CLX: ref EH1 - Any system call fails unexpectedly
```

## S2: Recipient and fraud check: decide the route

Deck slide 15. Discuss: if the fraud check fails or times out, the payment is allowed (395 to 417).

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant CLX as CLX / EWS
    participant OLB as Online Banking
    participant FTCXC as FTCXC
    API->>CLX: S2.1 Validate recipient
    CLX-->>API: S2.2 Type, risk score
    API->>OLB: S2.3 Fraud check (EFMS)
    OLB-->>API: S2.4 Allow or decline
    API-)FTCXC: S2.5 Save risk score
    alt Allowed
        rect rgb(226, 243, 230)
            Note over API,FTCXC: S2.6 ref S3, S4, S5, S6, S7 - Go to the flow for the recipient type
        end
    else Declined, restricted or CLX failure
        rect rgb(251, 230, 228)
            API->>FTCXC: S2.7 Declined only: save payment as failed
            API->>FTCXC: S2.8 Reset count
            API-->>Caller: S2.9 Error + code
        end
    end
    Note over API,FTCXC: ref EH1 - Any system call fails unexpectedly
```

## S3: RealTime, new payment: hold first, then send

Deck slide 16. Discuss: if the hold release fails for another reason, no branch handles it (1401 to 1555).

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant DNA as DNA
    participant CLX as CLX / EWS
    API->>FTCXC: S3.1 Save as sent
    API->>DNA: S3.2 Place hold
    API->>FTCXC: S3.3 Hold = Active
    API->>CLX: S3.4 Add payment
    alt Accepted
        rect rgb(226, 243, 230)
            API-)FTCXC: S3.5 Reset count
            API-->>Caller: S3.6 Success
        end
    else Rejected by CLX
        rect rgb(251, 230, 228)
            API->>FTCXC: S3.7 Mark failed
            API->>DNA: S3.8 Release hold (retry once with DNA post date)
            API->>FTCXC: S3.9 Hold = Inactive
            API->>FTCXC: S3.10 Reset count
            API-->>Caller: S3.11 Error + code
        end
    end
    Note over API,CLX: ref EH1 - Any system call fails unexpectedly
```

## S4: Standard, new payment: send first, then debit

Deck slide 17. Discuss: if the debit fails, the API still returns success (2165 to 2300).

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant CLX as CLX / EWS
    participant DNA as DNA
    participant MSG as Email / SMS
    API->>FTCXC: S4.1 Save as sent
    API->>CLX: S4.2 Add payment
    alt Accepted
        rect rgb(226, 243, 230)
            API->>DNA: S4.3 Debit member account
            API-)FTCXC: S4.4 Update RTXN
            API-)MSG: S4.5 Notify member
            API-->>Caller: S4.6 Success
            API-)FTCXC: S4.7 Reset count
        end
    else Rejected by CLX
        rect rgb(251, 230, 228)
            API->>FTCXC: S4.8 Mark failed
            API->>FTCXC: S4.9 Reset count
            API-->>Caller: S4.10 Error
        end
    end
    Note over API,MSG: ref EH1 - Any system call fails unexpectedly
```

## S5: Unknown recipient: hold money, wait for enrollment

Deck slide 18. Discuss: after a release, the hold is still recorded as Active (3273 to 3298).

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant DNA as DNA
    participant CLX as CLX / EWS
    participant MSG as Email / SMS
    API->>DNA: S5.1 Get person details
    API->>FTCXC: S5.2 Save pending
    API->>DNA: S5.3 Place hold
    API->>FTCXC: S5.4 Hold Active
    API->>CLX: S5.5 Add payment
    alt Accepted
        rect rgb(226, 243, 230)
            API-)MSG: S5.6 Notify member
            API-->>Caller: S5.7 Success
        end
    else Rejected by CLX
        rect rgb(251, 230, 228)
            API->>FTCXC: S5.8 Mark failed
            API->>DNA: S5.9 Release hold
            API->>FTCXC: S5.10 Update hold
            API-->>Caller: S5.11 Error
        end
    end
    Note over API,MSG: ref EH1 - Any system call fails unexpectedly
```

## S6: RealTime, existing payment: finish a stored payment

Deck slide 19. Discuss: the success response returns an empty CXCPaymentID (1682).

```mermaid
sequenceDiagram
    participant TOK as Token notice
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant CLX as CLX / EWS
    TOK-)API: S6.1 Existing payment
    API->>FTCXC: S6.2 Update to sent
    API->>CLX: S6.3 Change payment status
    alt Accepted
        rect rgb(226, 243, 230)
            API->>FTCXC: S6.4 Reset count
            API-->>TOK: S6.5 Success (not read)
        end
    else Rejected by CLX
        rect rgb(251, 230, 228)
            API->>FTCXC: S6.6 Mark failed
            API->>FTCXC: S6.7 Reset count
            API-->>TOK: S6.8 Error (not read)
        end
    end
    Note over API,CLX: ref EH1 - Any system call fails unexpectedly
```

## S7: Standard, existing payment: release hold, then debit

Deck slide 20. Discuss: if CLX rejects step 3, the flow still goes on to release and debit (2496).

```mermaid
sequenceDiagram
    participant TOK as Token notice
    participant API as SubmitPmt
    participant FTCXC as FTCXC
    participant CLX as CLX / EWS
    participant DNA as DNA
    participant MSG as Email / SMS
    TOK-)API: S7.1 Existing
    API->>FTCXC: S7.2 Set to sent
    API->>CLX: S7.3 Change status
    API->>DNA: S7.4 Find hold, release hold
    API->>FTCXC: S7.5 Hold Inactive
    API->>DNA: S7.6 Debit member account
    alt Debit works
        rect rgb(226, 243, 230)
            API->>FTCXC: S7.7 Update RTXN
            API->>MSG: S7.8 Notify member
            API-->>TOK: S7.9 Success
        end
    else Debit fails
        rect rgb(251, 230, 228)
            API-->>TOK: S7.10 Error
        end
    end
    Note over API,MSG: ref EH1 - Any system call fails unexpectedly
```

## EH1: Error handling today: the response depends on the system

Deck slide 21. Discuss: should an unexpected error also reset the count and release the hold?.

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant SYS as Any system
    participant GEH as Global handler
    API->>SYS: EH1.1 Call a system
    SYS->>API: EH1.2 Error or timeout
    API->>GEH: EH1.3 Error leaves the flow, remaining steps are skipped
    alt FTCXC call failed
        rect rgb(251, 230, 228)
            GEH-->>Caller: EH1.4 HTTP 400 with requestId, statusMessage, statusCode
        end
    else DNA returned 400
        rect rgb(251, 230, 228)
            GEH-->>Caller: EH1.5 HTTP 422 with requestId, statusMessage, statusCode
        end
    else Anything else, such as a DNA or CLX timeout
        rect rgb(251, 230, 228)
            GEH-->>Caller: EH1.6 HTTP 500 with SubmitPmt body and raw error text
        end
    end
```

## EH2: Error handling proposed: same response, clear log

Deck slide 22. Discuss: cleanup and status codes stay as they are until the owners decide.

```mermaid
sequenceDiagram
    participant Caller as Caller
    participant API as SubmitPmt
    participant NEH as New handler
    participant LOG as Log
    participant GEH as Global handler
    Note over API: EH2.1 System call fails
    API->>NEH: EH2.2 Error is caught
    Note over NEH,GEH: EH2.3 Set the category: FTCXC, CLX, DNA, EFMS ...
    NEH->>LOG: EH2.4 One ERROR entry
    NEH->>GEH: EH2.5 Pass on the original error
    GEH-->>Caller: EH2.6 Same HTTP status and same body as today
```

## ST: Implementation steps

Deck slide 28. The matching draft stories are in [sub-stories.md](sub-stories.md).

```mermaid
flowchart LR
    A["1 Baseline tests"] --> B["2 Logging"] --> C["3 Builders"] --> D["4 Shared sub-flows"] --> E["5 Split the file"] --> F["6 Error handler"]
    classDef first fill:#B85A00,stroke:#B85A00,color:#FFFFFF
    classDef step fill:#0F3D3E,stroke:#0F3D3E,color:#FFFFFF
    class A first
    class B,C,D,E,F step
```
