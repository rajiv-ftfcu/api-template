# Draft sub-stories for APIPOD-11555

Drafts for the breakdown session with the scrum master. **None has been created in Jira.** Story points are suggestions for the team to re-estimate, and DS numbers are placeholders for the real Jira keys.

**Ask the scrum master first:** APIPOD-11555 is already a Story, and Jira does not normally allow a Story under a Story. Choose one:

- **Sub-tasks** under APIPOD-11555: simplest, but the whole story closes at once.
- **Separate stories** linked to APIPOD-11555, or under one Epic: better when the work spans sprints. This looks like the better fit for 14 items.

## Fields shared by every draft

- Project: API POD
- App: `ft-p2p-process-api`
- API: `/p2p/v1/SubmitPmt`
- Initiative: Mulesoft iPaaS Implementation
- Fix version: API 2027.02.01 - TBD
- Related to: APIPOD-11555

**Rules for every story**

- One story per pull request, small enough to roll back alone.
- Request, response, HTTP status and downstream calls stay the same.
- The baseline tests pass before and after the change.
- Tests use mocks. They never call the endpoints configured in the code.
- Existing defects are kept as they are. They have [their own drafts](defect-tickets.md).

Line numbers refer to `p2pSubmitPmt.xml` in version 1.1.393 and will move after the first merge.

## Summary

| # | Title | Area | Points | Depends on |
| --- | --- | --- | --- | --- |
| DS-01 | Confirm decisions and collect sample payloads | Prepare | 2 | None |
| DS-02 | Set up MUnit and test the entry, recipient and fraud checks | Tests | 5 | DS-01 |
| DS-03 | Baseline tests for RealTime and Unknown payments | Tests | 5 | DS-02 |
| DS-04 | Baseline tests for Standard payments, errors and notifications | Tests | 5 | DS-02 |
| DS-05 | Structured, masked logging in SubmitPmt | Logging | 5 | DS-03, DS-04 |
| DS-06 | Mask member data in the shared logs | Logging | 3 | DS-05 |
| DS-07 | One builder for the final response | Reuse | 5 | DS-05 |
| DS-08 | Shared builders for payment and CLX requests | Reuse | 5 | DS-05 |
| DS-09 | Shared sub-flows for DNA hold and debit | Reuse | 5 | DS-08 |
| DS-10 | Shared sub-flows for notifications and failed payments | Reuse | 3 | DS-08 |
| DS-11 | Move fixed values to configuration | Reuse | 2 | DS-08, DS-09, DS-10 |
| DS-12 | Split the file by recipient type | Reuse | 3 | DS-07, DS-09, DS-10, DS-11 |
| DS-13 | One error handler for SubmitPmt | Errors | 3 | DS-12 |
| DS-14 | QA regression and release readiness | Release | 5 | DS-06, DS-13 |

Total: 56 suggested points.

```mermaid
flowchart LR
    D1["DS-01 Decisions"] --> D2["DS-02 Test setup"]
    D2 --> D3["DS-03 RealTime, Unknown tests"]
    D2 --> D4["DS-04 Standard, error tests"]
    D3 & D4 --> D5["DS-05 Logging"]
    D5 --> D6["DS-06 Shared log masking"]
    D5 --> D7["DS-07 Response builder"]
    D5 --> D8["DS-08 Request builders"]
    D8 --> D9["DS-09 Hold and debit"]
    D8 --> D10["DS-10 Notify and failed"]
    D9 & D10 --> D11["DS-11 Configuration"]
    D7 & D11 --> D12["DS-12 Split file"]
    D12 --> D13["DS-13 Error handler"]
    D6 & D13 --> D14["DS-14 QA and release"]
```

**Can run in parallel:** DS-03 with DS-04, DS-06 with DS-07 and DS-08, and DS-09 with DS-10. DS-07 to DS-10 all edit `p2pSubmitPmt.xml`, so expect merge conflicts and merge one at a time.

## DS-01: Confirm decisions and collect sample payloads

As the development team, we want the open questions answered and real sample responses, so that tests match how the systems behave.

**Scope**

- Get an answer and an owner for the six questions on slide 29.
- Collect masked DNA, CLX, EFMS and FTCXC responses, for success and failure.
- Confirm that business failures return HTTP 200 today.

**Acceptance criteria**

- Each question has a recorded answer, or an owner and a due date.
- Samples are stored with no real member data.
- The status code wording in APIPOD-11555 is agreed: keep today's codes or change them separately.

## DS-02: Set up MUnit and test the entry, recipient and fraud checks

As a developer, I want automated tests around the checks every payment goes through, so that I can change the code safely.

**Scope**

- Add MUnit to `pom.xml` and create `src/test/munit/`.
- Mock every system.
- Cover diagrams S1 and S2, lines 12 to 1081.

**Acceptance criteria**

- Tests run in the build with no network calls.
- Covered: not allowed, duplicate, missing or malformed `CXCPaymentID`, and empty, valid and invalid memo.
- Covered: CLX failure, restricted recipient, debit card organizations, and fraud allow, decline, error and timeout.
- Each test checks the HTTP status, the response body and the order of system calls.

## DS-03: Baseline tests for RealTime and Unknown payments

As a developer, I want today's RealTime and Unknown behavior captured in tests, so that the refactor cannot change it by accident.

**Scope**

- Diagrams S3, S5 and S6.
- Lines 1082 to 1871 and 2886 to 3370.

**Acceptance criteria**

- RealTime new: success, hold fails, CLX rejects, post date retry, other release failure.
- RealTime existing: success and failure.
- Unknown: success, hold fails, CLX rejects, missing `PersonNumber`.
- Known defects are captured as they are today and labelled with their defect number.

## DS-04: Baseline tests for Standard payments, errors and notifications

As a developer, I want today's Standard, error and notification behavior captured in tests, so that money movement stays the same.

**Scope**

- Diagrams S4, S7 and EH1.
- Lines 1895 to 2885, and `global-error-handler.xml`.

**Acceptance criteria**

- Standard new: success, CLX rejects, DNA debit fails.
- Standard existing: success, CLX failure, debit failure.
- An error and a timeout from each system return the same status and body as today.
- Email and SMS are covered, and a provider failure on a background notification does not affect the response.
- The hold release check at line 2509 is captured with a real DNA sample.

## DS-05: Structured, masked logging in SubmitPmt

As a support engineer, I want clear logs with a correlation ID, so that I can find out why a payment failed.

**Scope**

- Create a `submitpmt-log` sub-flow and a masking module.
- Replace the 104 loggers in `p2pSubmitPmt.xml`.
- Start with the lines that log full payloads: 77, 79, 417, 573, 575, 1678, 2457, 2492, 2494, 2706 and 2708.

**Acceptance criteria**

- INFO is used for milestones, ERROR for failures and DEBUG for details.
- Every entry has the same JSON fields, including `correlationId`, `requestId`, `step` and `outcome`.
- Account numbers show the last four digits only. Recipient tokens and names are masked.
- `Pin`, `TaxId` and client credentials are never logged.

## DS-06: Mask member data in the shared logs

As a security reviewer, I want shared logs to hide member data, so that masking SubmitPmt is not undone elsewhere.

**Scope**

- `ft-p2p-process-api.xml`, line 234, logs every request body.
- `global-error-handler.xml` logs full error responses.
- Reuse `showLast4`, defined at line 143 of `ft-p2p-process-api.xml`.

**Acceptance criteria**

- SubmitPmt requests and errors appear masked in the shared logs.
- Responses for all other endpoints are unchanged.
- Teams that use these logs are told before release.

**Decision needed:** these files serve every endpoint. Confirm in DS-01 that this belongs to APIPOD-11555.

## DS-07: One builder for the final response

As a developer, I want one place that builds the SubmitPmt response, so that a field change is made once instead of 20 times.

**Scope**

- Create `response.dwl` under `src/main/resources/dwl/submitpmt/`.
- Replace the 20 responses between lines 697 and 3342.

**Acceptance criteria**

- All 20 responses use the shared builder.
- Every response matches the baseline field for field.
- Existing differences are kept, including the `Errorcode` spelling at line 1016.

## DS-08: Shared builders for payment and CLX requests

As a developer, I want shared request builders, so that repeated mappings live in one place.

**Scope**

| Request | Copies | Lines |
| --- | --- | --- |
| Payment insert | 5 | 609, 940, 1098, 1911, 2927 |
| CLX validate recipient | 2 | 204, 871 |
| CLX add payment | 3 | 1217, 1965, 3065 |
| CLX change payment status | 2 | 1635, 2379 |

**Acceptance criteria**

- Each request type has one builder, and differences are passed as parameters.
- Requests sent to FTCXC and CLX match the baseline.
- `Clx_Flow` keeps its name, because `P2PRequestPayment.xml` also uses it.

## DS-09: Shared sub-flows for DNA hold and debit

As a developer, I want one sub-flow for holds and one for debits, so that money movement logic is easy to review.

**Scope**

- Hold requests: 1153, 1365, 1404, 2458, 2536, 3002 and 3245.
- Hold record updates: 1191, 1435, 1497, 2510, 2569, 3040 and 3274.
- Debits: 2049 and 2596. RTXN updates: 2175 and 2717.

**Acceptance criteria**

- Hold, release and debit calls match the baseline in content and order.
- Differences are parameters: effective date, sequence number source, and Active or Inactive.
- A second developer who knows the DNA flows reviews the change.

## DS-10: Shared sub-flows for notifications and failed payments

As a developer, I want shared steps for notifying members and marking payments failed, so that each is maintained once.

**Scope**

- Notifications: 1792, 2208, 2744 and 3151.
- Failed payment updates: 1713 and 3405.
- Move `ResetTransactionCount-flow` (3371) to the common file.

**Acceptance criteria**

- Message text, subject and timing match the baseline.
- Notifications that run in the background still do. The one at line 2744 stays in the main path.
- Payment status and failure reason match the baseline.

## DS-11: Move fixed values to configuration

As a developer, I want fixed values in configuration, so that they can change without a code change.

**Scope**

- Organization ID `FTF`: 647, 978, 1134, 1250, 1947, 1998, 2977 and 3098.
- Hold type `P2PH`, and card organization IDs `VSA`, `MSC` and `VS1` (line 414).
- The DNA post date error text (line 1402), the SMS wording and the support phone number.

**Acceptance criteria**

- Values are in every `configuration-*.yaml` file and match today's values.
- No secret is added to a configuration file.
- The app fails at startup, not during a payment, if a value is missing.

## DS-12: Split the file by recipient type

As a developer, I want smaller files, so that I can find and review one payment flow at a time.

**Scope**

- Create `submitpmt-realtime.xml`, `submitpmt-standard.xml`, `submitpmt-unknown.xml` and `submitpmt-common.xml`.
- Keep `p2pSubmitPmt_Subflow` in `p2pSubmitPmt.xml` as the main flow.

**Acceptance criteria**

- This change only moves code.
- `p2pSubmitPmt_Subflow` keeps its name, so the API and the token status notification still work.
- Background steps stay in the background.

## DS-13: One error handler for SubmitPmt

As a support engineer, I want every unexpected failure logged once with its cause, so that I know which system failed.

**Scope**

- Wrap the main flow in one `try` with an `on-error-propagate` handler. See diagram EH2.
- Log the category: validation, FTCXC, CLX, DNA, EFMS or notification.

**Acceptance criteria**

- Each unexpected failure creates one structured ERROR entry from SubmitPmt.
- The caller receives the same HTTP status and body as today.
- Fraud check and background notification failures are logged as ERROR, and the payment outcome does not change.

**Out of scope:** new status codes, resetting the count or releasing holds after an unexpected error. These change behavior and need an owner's decision.

## DS-14: QA regression and release readiness

As the product owner, I want proof that nothing changed for members, so that we can release with confidence.

**Scope**

- Run every recipient type end to end in QA, using the team's normal QA process.
- Test token activation with pending payments, and RequestPayment, because both share this code.

**Acceptance criteria**

- Ledger entries and holds in DNA are confirmed for one payment of each recipient type.
- QA logs contain no unmasked member data.
- The rollback steps are written and reviewed.
- Test evidence is attached to APIPOD-11555.

## How the drafts cover APIPOD-11555

| Acceptance criterion | Covered by |
| --- | --- |
| Common functionality extracted into reusable components | DS-07, DS-08, DS-09, DS-10 |
| Duplicate code minimized without changing functionality | DS-07 to DS-12 |
| Standardized error handling for all failure scenarios | DS-13 |
| Meaningful INFO, ERROR and DEBUG logs with correlation IDs | DS-05, DS-13 |
| Sensitive information excluded or masked in logs | DS-05, DS-06 |
| API contracts and integrations unchanged | DS-02, DS-03, DS-04, checked in every story |
| Regression testing confirms no functional impact | DS-14 |

The scope text of APIPOD-11555 also asks for "appropriate HTTP status codes". No draft changes them, because that conflicts with an unchanged contract. DS-01 settles it.
