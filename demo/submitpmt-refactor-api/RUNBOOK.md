# SubmitPmt refactor demo: runbook

One small Mule app that shows the proposed SubmitPmt design. It has the API, an APIkit router, the refactored flow and simulated systems. It makes no outbound calls: there is no `http:request`, database, MQ or Splunk connection in the app.

- Address: `http://127.0.0.1:8082/p2p`
- Postman: `postman/SubmitPmt-refactor-demo.postman_collection.json`
- Demo time: about 15 minutes, steps 1 to 9

## Part A: Set up (once)

Do these one at a time. Stop at the first one that does not match and send Claude a screenshot.

### A1. Get the code

Pull `main`. You should have the folder `demo/submitpmt-refactor-api`.

### A2. Import it into Anypoint Studio

1. **File > Import > Anypoint Studio > Anypoint Studio project from File System**.
2. Choose `demo/submitpmt-refactor-api`. Leave the runtime at Mule 4.7 or later, with Java 17.
3. Wait for Maven to finish.

**You should see:** the project with no red marks, and 9 files in `src/main/mule`.

Studio may download connectors from MuleSoft here. The connector versions are the ones your main API uses, so most should already be on your computer.

### A3. Run it

Right-click the project, then **Run As > Mule Application**.

**You should see:** `DEPLOYED` next to `submitpmt-refactor-api` in the console.

### A4. Import the Postman collection

Import the file from the `postman` folder, then send **0.1 Health**.

**You should see:** `"appStatus": "RUNNING"` and one green test.

### A5. Rehearse

Run the whole collection once with **Run collection**. All 29 requests should be green. In the demo, send them one at a time.

To prove that nothing leaves your computer, turn off Wi-Fi after A3 and run it again.

## Part B: The demo

After each request, open two tabs in Postman:

- **Test Results**: is the result the same as today?
- **Visualize**: the log entries and the calls to systems, in order.

### Step 1. Show the main flow

**Open** `submitpmt.xml` and show `p2pSubmitPmt_Subflow`.

**Say:** "This is the whole payment on one page: entry checks, recipient, fraud, pay by type, response. Today this sub-flow is about 1,070 lines. Here it is 30."

Then show `submitpmt-realtime.xml`, `submitpmt-standard.xml` and `submitpmt-unknown.xml`. "Each recipient type has its own file." (DS-12)

### Step 2. A payment that works

**Send** 1.1 RealTime recipient.

**You should see:** `"Error": false`, and seven log entries from `REQUEST_RECEIVED` to `COMPLETED`.

**Say:** "Seven lines tell the whole story. Today the file has 104 loggers, all at INFO."

**Show** the same lines in the Studio console. Copy the ID from **Visualize** and search for it. One looks like this:

```text
INFO  10:15:02.114 submitpmt: {"correlationId": "DEMO-REALTIME-1766570000000","requestId": "DEMO-REQUEST","step": "PAYMENT","outcome": "accepted by CLX","cxcPaymentId": "FTDADZF6WAD0","tokenType": "RealTime","elapsedMs": 42}
```

There is no name, account number or recipient address in it. (DS-05)

### Step 3. The other recipient types

**Send** 1.2 Standard, then 1.4 Unknown. Compare the call lists.

**Say:** "Standard sends and then debits. Unknown holds the money and waits. Both use the same shared steps." (DS-08, DS-09, DS-10)

**Show** `submitpmt-common.xml`, then `dwl/payment-insert.dwl`: one builder instead of five copies.

### Step 4. A payment our checks reject

**Send** 2.5 Fraud check declines.

**You should see:** HTTP 200 with `Error: true`, as today, and a red log entry that names `EFMS`.

**Show** `dwl/response.dwl`: one builder for all 20 responses. (DS-07)

### Step 5. A payment CLX rejects

**Send** 3.1 CLX rejects a RealTime payment.

**You should see:** the payment marked as failed, the hold released, the count reset, and a red log entry that names `CLX`.

### Step 6. The error handler

**Send** 4.1, 4.2 and 4.3, one after the other.

| Request | HTTP status | Log says |
|---|---|---|
| 4.1 FTCXC is down | 400 | `FTCXC`, `APP:BAD_REQUEST` |
| 4.2 DNA returns 400 | 422 | `DNA`, `DNA:BAD_REQUEST` |
| 4.3 CLX times out | 500 | `CLX`, `CLX:TIMEOUT` |

**Say:** "The callers see exactly what they see today. What is new is one ERROR line that says which system failed and at which step." (DS-13)

**Show** `error-handling.xml`.

### Step 7. Known problems become visible

**Send** 5.1 Debit fails, member is told it worked.

**You should see:** `"Error": false`, and a red `DEBIT` entry: "failed, but the payment was already sent".

**Say:** "This problem exists today. The refactor does not change it, because that needs a business decision. But now it leaves an ERROR log." (Defect 1)

If there is time, send 5.2: the fraud check is down and the payment still goes out. (Defect 3)

### Step 8. Turn on DEBUG

1. In `src/main/resources/log4j2.xml`, change `submitpmt.debug` from `INFO` to `DEBUG`.
2. Save, wait for `DEPLOYED`, and send 1.1 again.

**You should see:** every system request and reply in the console, with names, tokens and addresses shown as `****` and account numbers cut to the last four digits. Set it back to `INFO` afterward.

### Step 9. How this reaches the real API

**Open** `system-callers.xml`.

**Say:** "Only this file knows how to reach a system. In the real API, each simulated step becomes the HTTP request we have today."

Then show the order of work in `docs/submitpmt-refactor/sub-stories.md`: tests first, then logging, then reuse, then the error handler.

## Numbers for questions

| | Today | This demo |
|---|---|---|
| Main sub-flow | about 1,070 lines | 30 lines |
| Flow logic | 1 file, 3,473 lines | 7 XML files, about 1,050 lines, plus 22 DataWeave files, about 580 lines |
| Loggers | 104, all INFO | 1 log sub-flow with INFO and ERROR, 1 DEBUG sub-flow |
| Response builders | 20 | 1, plus 1 for unexpected errors |
| Payment insert builders | 5 | 1 |

The demo leaves some parts out (see below) and its system calls are simulated, so do not quote the difference as the exact saving.

## How it was checked

Claude recorded today's `p2pSubmitPmt.xml` (the copy in `demo/ft-p2p-process-api-demo`) with 41 requests: every payment path, rejection and failure in this demo, and some more. The same requests then ran through this app, comparing HTTP status, response body, every request sent to a system, and the order of the main calls.

**40 of 41 match. One differs on purpose:** when CLX rejects an existing RealTime payment, today's code fails while building the email, so the member is not told. It reads `PaymentInsertRes.CreatedDate`, which is only set for new payments. The shared step uses the payment record that exists on both paths, so the email goes out. This is a new finding, not one of the ten defects. Agree on it with the team.

**Limit:** both versions ran in a simulator that runs the XML with the real DataWeave engine, not in a Mule runtime. Your run in Studio is the first one on real Mule.

## Kept as it is today

The refactor keeps defects 1, 2, 3 and 5 to 10 from `docs/submitpmt-refactor/defect-tickets.md`, so the comparison is fair. Search the flows for `Kept as today`.

## Left out of the demo

- Defect 4: the debit card rejection that never runs.
- The extra calls when a payment has a `PaymentRequestID` (request money).
- The log database.
- The HTML email templates. The email text here is short.

The real refactor still needs all of them, apart from defect 4, which needs a decision.

## Check with real data

The simulated replies come from the fields the code reads, not from real responses. Check these against real DNA samples (DS-01):

1. **Hold date.** If the DNA hold inquiry returns `effectiveDate`, an existing Standard payment fails after CLX was told it was sent. To see it, send 1.6 with the header `DEMO-STANDARD_HOLD_DATE-1`.
2. **Hold release retry (5.5).** The retry reads the sequence number from the failed reply. If DNA does not return one, the retry fails.

## If something goes wrong

| What you see | What to do |
|---|---|
| Red marks after import | Right-click the project, **Maven > Update Project**. If they stay, send Claude the **Problems** tab |
| `Could not resolve` or `401` for a connector | Use the same Maven `settings.xml` as your main API |
| `Address already in use` | Stop the app that uses 8082, or change `port` in `config/config.yaml` and `baseUrl` in Postman |
| App does not reach `DEPLOYED` | Send Claude the console from the first `ERROR` or `Caused by` line |
| Postman cannot connect | Check for `DEPLOYED`, then turn off the proxy in Postman's settings |
| A red test in Postman | Send Claude **Test Results**, the response **Body** and **Visualize** |

Do not include passwords, tokens or your `settings.xml` in a screenshot.
