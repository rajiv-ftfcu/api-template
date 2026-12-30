# SubmitPmt local demo

**Showing the proposed refactor?** Start with [submitpmt-refactor-api/RUNBOOK.md](submitpmt-refactor-api/RUNBOOK.md). It is one small app on port 8082. The rest of this page is the older demo of today's code, which can run next to it.

Runs SubmitPmt on one computer, with no real systems involved.

| Folder | What it is | Address |
|---|---|---|
| `ft-p2p-stub-app` | Stand-in for FTCXC, CLX / EWS, EFMS, DNA, email and Twilio | `http://127.0.0.1:8091` |
| `ft-p2p-process-api-demo` | Demo build of the main API, SubmitPmt only | `http://127.0.0.1:8081/p2p` |
| `postman` | Collection with 28 requests | |

The demo settings are in `ft-p2p-process-api-demo/src/main/resources/config/configuration-demo.yaml`.

**Do not run the full main API for this demo.** Changing its properties file is not enough: Splunk's address is fixed in its `log4j2.xml`, and its HTTPS, MQ, S3 and database connections are fixed in `configs.xml`.

## Set up in Anypoint Studio

1. Pull `main`.
2. **File > Import > Anypoint Studio > Anypoint Studio project from File System**. Import `demo/ft-p2p-stub-app`, then `demo/ft-p2p-process-api-demo`.
3. Wait for Maven to finish. The first build may download connectors from MuleSoft. The versions match the main API, so most should already be on your computer.
4. **Run > Run Configurations > Mule Applications**. Create one configuration, tick both projects and run it. Use Mule 4.7 or later with Java 17.
5. Wait until the console shows `DEPLOYED` for both apps.
6. In Postman, import `demo/postman/SubmitPmt-local-demo.postman_collection.json`.
7. Run folder 0 to check that both apps answer.

To prove nothing leaves the computer, turn off Wi-Fi after both apps are deployed, then run the collection.

## Run the demo

Send one request, then open:

- **Test Results**: expected result, and which systems were and were not called.
- **Visualize**: every call the stub received, in order.
- **Studio console**: search for the correlation ID, for example `DEMO-CLX_TIMEOUT-`. Lines with `STUB` come from the stub app.

Each request picks its scenario through the `X-Correlation-ID` header: `DEMO-<SCENARIO>-<number>`.

A 10 minute order: 1.1, 1.2, 2.5, 3.1, 4.1, 4.3, 5.1, 5.2.

To also see the rows the real app writes to its log database, set `com.mulesoft.ft.logging-levels.debug` to `DEBUG` in the demo app's `log4j2.xml` and restart. Search for `DEMO DB LOG ROW`.

## What the demo shows

This is **today's behavior, before the refactor**. Some tests pass because they check a known problem. Run the same collection after each refactoring step to see what changed.

## How the demo build differs from the main API

The SubmitPmt logic, logging sub-flows and global error handler come from version 1.1.393. The changes are:

- `p2pSubmitPmt.xml`: the Oracle post date call goes to the stub.
- `common.xml`: the SQL Server log insert is a console log line.
- `shared-subflows.xml`: three sub-flows copied out of larger files, plus one flow that is never called and only declares error types.
- `ft-p2p-process-api.xml`: only SubmitPmt and health are mapped, with a local API file.
- `configs.xml`: the same connection names, pointing to the stub over HTTP.
- `log4j2.xml`: console and local file only.
- Removed: IBM MQ, S3, both databases, API Autodiscovery, secure properties, Splunk, keystores.
- Timeouts are 5 seconds.

## Things to check against the real systems

The stub's replies are based on the fields the code reads, not on recorded responses. Compare them with real samples, especially DNA.

1. **Existing Standard payment.** If DNA returns `effectiveDate` on the hold, building the release request fails. CLX has already been told the payment is sent. To see it, send request 1.6 with the scenario `EXISTING_STANDARD_HOLD_DATE`.
2. **Hold release retry (5.3).** The retry reads the sequence number from the failed reply. If DNA does not return one there, the retry fails.
3. **Error body.** After a hold is saved, a later failure returns a short body (`statusMessage`, `statusCode`, `requestId`) instead of the SubmitPmt fields.

## If something fails

- **Port in use**: close the app using 8081 or 8091. The full main API also uses 8081.
- **HTTP 500 with `Connection refused`**: the stub app is not running.
- **HTTP 599 from the stub**: a problem in the stub itself. See its console.
- **Connector not found**: use the same Maven settings you use for the main API.
