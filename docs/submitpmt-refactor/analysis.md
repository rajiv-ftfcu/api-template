# APIPOD-11556: SubmitPmt refactor analysis

Dec 24, 2026 · Sivaji Nandimandalam

## Summary

SubmitPmt can be refactored without changing its contract, provided tests that capture today’s behaviour are written first. The project has no MUnit tests, and the code has several quirks that callers may rely on.

- **Size:** `p2pSubmitPmt.xml` is 3,473 lines, with 9 sub-flows, 104 active loggers and 20 separately built final responses.
- **Main opportunity:** most of the file is repeated request building and repeated calls. Seven reusable components cover it.
- **Main conflict:** APIPOD-11555 asks for “appropriate HTTP status codes” and also for an unchanged contract. Business failures appear to return HTTP 200 today, so both cannot be met. This analysis recommends keeping the contract.
- **Defects found:** ten existing behaviours look wrong, and some affect money movement. They need their own tickets because fixing them changes functionality.

This analysis comes from reading the source of `ft-p2p-process-api` 1.1.393. Nothing was run, so items marked “confirm” need a test or a sample payload.

## Current implementation

`p2pSubmitPmt_Subflow` has two callers, and both must keep working:

- **The API:** `POST /p2p/v1/SubmitPmt`, synchronous.
- **The token status notification:** when a token becomes active, `P2POnTokenStatusChangeNotification.xml` calls the sub-flow once per pending payment. It passes `ExistingPayment: true`, runs inside an `async`, and ignores the response.

```mermaid
flowchart TD
    Q["SubmitPmt request"] --> C1["1. Live count and duplicate check (FTCXC)"]
    C1 --> C2["2. Memo check (FTCXC)"]
    C2 --> C3["3. Validate recipient (CLX)"]
    C3 --> C4["4. Fraud decision (EFMS)"]
    C1 -->|blocked| X["Rejected<br/>Reset live count<br/>Return Error: true"]
    C2 -->|invalid memo| X
    C3 -->|not successful| X
    C4 -->|decline| X
    C4 --> RT["RealTime<br/>Place DNA hold<br/>Add payment (CLX)"]
    C4 --> SD["Standard<br/>Add payment (CLX)<br/>Debit account (DNA)"]
    C4 --> UK["Unknown<br/>Place DNA hold<br/>Add payment (CLX)<br/>Stored as pending"]
    C4 --> RS["Restricted<br/>No payment sent<br/>Return Error: true"]
```

Detailed diagrams are in [flow-diagrams.md](flow-diagrams.md).

Existing payments skip the live-count and duplicate checks. The RealTime and Standard flows then update the stored payment instead of inserting a new one. The Unknown flow has no existing-payment branch.

### Dependencies

| System | Used for | Called through |
| --- | --- | --- |
| FTCXC data service | Live count and duplicate check, customer, memo, payment, hold and risk records | `FTCXCdatabasecall`, `FTCXC_call_common_OnNewPaymentNotification` |
| CLX / EWS (SOAP) | Validate recipient, add payment, change payment status, change payment request | `Clx_Flow` |
| Online Banking PAPI | EFMS fraud decision | Inline HTTP request |
| DNA through the Utility API | Account holds, hold inquiry, ledger debit, person details | `DNAutility-flow`, `call-to-utilityApi` |
| DNA database | System post date | `DNA-GetPostDate-Sub_Flow` |
| Email and Twilio | Member notifications | Inline HTTP request, `twilio-implFlow` |

`P2PRequestPayment.xml` also calls `Clx_Flow`, which is defined in this file. Moving or renaming it affects that API.

## Reusable components

Seven components remove most of the duplication. The copies are not identical, so each difference must become a parameter rather than be merged away.

| Component | Copies today | Differences to keep |
| --- | --- | --- |
| Final response builder | 20 responses | `ErrorCode` source, which optional fields appear, and the `Errorcode` spelling on the duplicate path (line 1016) |
| Payment insert request | 5 (lines 659, 990, 1146, 1959, 2995) | Status, failure reason, name defaults, and sender address on Unknown only |
| CLX request builders | Add payment 3, validate recipient 2, change status 2 | Known or unknown recipient, real-time flag, address rules, null handling |
| DNA hold: place, release, record | 7 DNA requests, 7 hold updates | Effective date, sequence number source, Active or Inactive |
| DNA ledger debit and RTXN update | 2 each | Reads from `PaymentInsertRes` or `UpdatePaymentStatusRes` |
| Member notification (email or SMS) | 4 | Template, subject, SMS text, and when it is sent |
| Payment update on failure | 2 (lines 1752, 3445) | Source variable, `DeliveryTime` |

The request and response builders fit best as DataWeave files under `src/main/resources/dwl/submitpmt/`. The calls fit best as sub-flows.

### Consolidate connector calls later

The project has four FTCXC wrappers, two CLX SOAP wrappers and at least three Utility API wrappers. They handle errors differently: `FTCXCdatabasecall` turns every failure into `APP:BAD_REQUEST`, while `FTCXC_call_common_OnNewPaymentNotification` lets the HTTP error through. Swapping one for another changes the error response, so SubmitPmt should keep its current wrappers in this ticket.

### Configuration to externalize

- Organization ID `FTF`, which is hardcoded next to `p('clx.org')`
- Hold type `P2PH`
- Debit card organization IDs `VSA`, `MSC` and `VS1`
- The DNA post-date error text that the RealTime flow matches on
- SMS wording and the support phone number

## Error handling

The file has two local error handlers: one for the `CXCPaymentID` check and one around the EFMS call. Every other failure goes to `global-error-handler`, where the response depends on which system failed.

| Failure | HTTP status today | Body today |
| --- | --- | --- |
| Business failure (memo, restricted token, CLX rejection) | 200 | SubmitPmt response with `Error: true` |
| FTCXC call fails for any reason (except the RTXN update, which uses another wrapper) | 400 | `requestId`, `statusMessage`, `statusCode` |
| DNA returns 400 | 422 | `requestId`, `statusMessage`, `statusCode` |
| Other failure, such as a DNA 500 or a CLX timeout | 500 | SubmitPmt response, with the raw error detail in `ErrorCode` |

Business failures return 200 because the flow sets `statusCode` to 500 but the listener reads `httpStatus`, which SubmitPmt never sets. Confirm this against a deployed environment.

### Gaps

- **No cleanup:** an unexpected error skips `ResetTransactionCount-flow` and does not release a DNA hold already placed.
- **Raw errors reach callers:** `error.detailedDescription` is returned as `ErrorCode`.
- **EFMS failures are hidden:** HTTP statuses up to 504 count as success, and real errors are logged at INFO without the cause.
- **Unusual error type:** the `CXCPaymentID` check raises `*:BAD_REQUEST`. Confirm it resolves as intended. Changing it to `APP:BAD_REQUEST` would change the response from 422 to 400.

### Proposal

1. Wrap the SubmitPmt sub-flow in one `try` with its own error handler.
2. In that handler, log one structured ERROR entry, then re-raise the original error so the global handler returns the same status and body.
3. Tag each log entry with an internal category: validation, FTCXC, CLX, DNA, EFMS or notification.
4. Keep notification failures inside their `async`, and log them as ERROR.
5. Leave status codes, cleanup on error and raw `ErrorCode` text as they are until the owners decide. All three are functional changes.

## Logging

All 104 active loggers in the file write at INFO, so failures cannot be filtered by level and member data reaches Splunk.

### Gaps

- **Sensitive data:** lines 77, 79, 417, 573, 575, 1678, 2457, 2492, 2494, 2706 and 2708 log full payloads or responses. These can include account numbers, recipient tokens and names.
- **Same problem outside this file:** the main API flow logs every request body at INFO, and the global handler logs the full error response. Masking SubmitPmt alone will not satisfy the acceptance criterion.
- **Failures look like successes:** “processing failed” messages are INFO. Line 665 reports status “sent” for a payment stored as “failed”. RealTime, Standard and Unknown always log “processed successfully” on return.
- **Hard to trace:** most messages carry no payment ID, and one logger (line 3148) is empty. The log pattern in the file appender includes the correlation ID, but the Splunk appender sets no pattern.
- **Little detail at DEBUG:** the file has no DEBUG loggers of its own. It relies on the shared `app-debug-logging`, which stores payloads in a database.

### Proposal

Use one shared `submitpmt-log` sub-flow that writes the same JSON fields every time: `correlationId`, `requestId`, `cxcPaymentId`, `step`, `tokenType`, `outcome`, `errorCategory`, `errorType` and `elapsedMs`.

| Level | What to log |
| --- | --- |
| INFO | Request received, checks passed, recipient validated, fraud decision, token type, payment submitted, request completed |
| ERROR | Any failed call or business failure, with category, error type and downstream status |
| DEBUG | Before and after each downstream call, with masked payloads |

Mask account numbers to the last four digits, and mask recipient tokens and names. Never log `Pin`, `TaxId` or client credentials. The main API flow already has a `showLast4` function that can move to a shared DataWeave module.

## Impacts and risks

The refactor should change no request, response or downstream call. The main risk is “fixing” a quirk by accident while merging similar code.

### Existing behaviour that looks wrong

Draft tickets for all ten: [defect-tickets.md](defect-tickets.md)

Keep each of these as is during the refactor, and raise it separately. The first five can affect payments.

| # | Behaviour | Lines | Possible effect |
| --- | --- | --- | --- |
| 1 | Standard, new payment: if the DNA debit fails after CLX accepts the payment, the API still returns success and notifies the member | 2165–2300 | Payment sent without debiting the member |
| 2 | Standard, existing payment: if the CLX status change fails, the flow only logs it and continues to the hold release and debit steps | 2428–2707 | Debit for a payment CLX did not accept, or an unhandled error |
| 3 | Fraud check: an EFMS error, timeout or empty response is treated as “allow” | 395–417 | Payment sent without a fraud decision |
| 4 | Debit card check: `IsDebitCard` holds the text “true” but is compared with the boolean `true` | 414, 683 | The debit card rejection probably never runs |
| 5 | RealTime: if CLX rejects the payment and the hold release then fails for a reason other than post date, no branch handles it | 1393–1555 | Live count not reset, hold may remain, and the DNA request is returned as the API response |
| 6 | When the live transaction count blocks a payment, the flow resets that count | 1032–1033 | An immediate retry could pass while the first payment is still running |
| 7 | Unknown: after a failed payment, the hold is recorded as Active even though a release was requested | 3273–3298 | Hold status in the database differs from DNA |
| 8 | Existing payments return `CXCPaymentID` from a variable that path never sets | 1682, 2800 | Null payment ID in the success response |
| 9 | Existing Standard email uses a fixed `MessageId` | 2770 | Emails may be treated as duplicates |
| 10 | Unknown SMS leaves out the amount | 3195–3207 | Incomplete message to the member |

### Refactoring risks

| Risk | Mitigation |
| --- | --- |
| Response fields or spelling change when 20 responses become one builder | Compare every response path against a saved baseline |
| Variables behave differently when steps move between `async` and synchronous scopes | Keep existing `async` boundaries |
| DNA response parsing varies (`errors.Error.ErrorMessage` and `errors.error.errorMessage`, with and without `[0]`) | Collect real DNA responses before merging the parsing |
| `clxRes` is reused for a different response on the Standard existing path (line 2428) | Use a separate variable, and check later reads |
| Bad input is not rejected early, because `disableValidations` is “true” | Include missing and null fields in the tests |

## Technical approach

Refactor in small steps, each in its own pull request and each passing the same baseline tests.

1. **Baseline tests.** Add MUnit and capture responses and downstream requests for every path below, with all systems mocked.
2. **Logging.** Add the shared log sub-flow and masking, then replace the 104 loggers.
3. **DataWeave builders.** Move request and response mappings to `.dwl` files, one component at a time.
4. **Shared sub-flows.** Extract holds, ledger debit, notifications and payment update.
5. **Split the file.** Keep `p2pSubmitPmt_Subflow` as the orchestrator under its current name, so both callers are unaffected.
6. **Error handler.** Add the local handler that logs and re-raises.

### Code changes

| File | Change |
| --- | --- |
| `p2pSubmitPmt.xml` | Reduce to orchestration: checks, recipient validation, fraud check, token routing |
| `submitpmt-realtime.xml`, `submitpmt-standard.xml`, `submitpmt-unknown.xml` (new) | One token flow each |
| `submitpmt-common.xml` (new) | Holds, ledger debit, notification, payment update, count reset, logging |
| `resources/dwl/submitpmt/*.dwl` (new) | Request and response builders, masking |
| `ft-p2p-process-api.xml`, `global-error-handler.xml` | Mask logged payloads only. These are shared by every endpoint |
| `configuration-*.yaml` | Externalized values, the same in every environment at first |
| `pom.xml`, `src/test/munit/` | MUnit plugin, dependencies and test suites |

## Regression testing

Every test compares the HTTP status, the response body, and the order and content of downstream calls with the baseline. Generated IDs and timestamps are ignored.

| Area | Scenarios |
| --- | --- |
| Entry checks | Not allowed; duplicate; existing payment with a missing or malformed `CXCPaymentID`; empty, valid and invalid memo |
| Recipient validation | CLX failure; RealTime, Standard, Restricted and Unknown tokens; debit card organization IDs |
| Fraud check | Allow; decline with and without a payment request; HTTP 500; timeout; no risk score; no transaction ID |
| RealTime | Success; hold fails; CLX rejects and the hold is released; post-date retry; other release failure; existing payment success and failure |
| Standard | Success; CLX rejects; DNA debit fails; existing payment success, CLX failure and debit failure |
| Unknown | Success; hold fails; CLX rejects; missing `PersonNumber` |
| Unexpected errors | FTCXC, DNA, CLX and database errors and timeouts at each step |
| Notifications | Email and SMS for each outcome; provider failure does not affect the response |
| Logs | Expected level and fields; no unmasked account number, token, name, `Pin` or `TaxId` |

Also run an end-to-end check in QA for token activation with pending payments, and for RequestPayment, which shares `Clx_Flow`. Confirm ledger entries and holds in DNA for one payment of each token type.

## Open questions

- [ ] Do callers depend on HTTP 200 for business failures? This decides how the status code criterion in APIPOD-11555 is read.
- [ ] Should a payment go through when EFMS is unavailable?
- [ ] Is there a reconciliation process that catches a CLX payment with no DNA debit?
- [ ] Should debit card tokens be rejected?
- [ ] Is masking the shared API and error handler logs in scope for APIPOD-11555, or a separate ticket?
- [ ] Who can provide sample DNA, CLX and EFMS responses for the baseline tests?
