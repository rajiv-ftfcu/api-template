# SubmitPmt defect tickets (drafts)

Ten drafts, most urgent first. None has been created in Jira. All were found by reading version 1.1.393, so reproduce each one before fixing it. Priorities are suggestions.

**Fields shared by every ticket**

- Project: API POD
- Type: Bug
- App: `ft-p2p-process-api`
- API: `/p2p/v1/SubmitPmt`
- File: `p2pSubmitPmt.xml`, unless the ticket says otherwise
- Related to: APIPOD-11555

| # | Title | Suggested priority | Decision needed first |
| --- | --- | --- | --- |
| 1 | Standard payment returns success when the DNA debit fails | Critical | Yes |
| 2 | Existing Standard payment continues after the CLX status change fails | Critical | No |
| 3 | Payment is allowed when the EFMS fraud check fails | Critical | Yes |
| 4 | Debit card rejection never runs | Major | Yes |
| 5 | Failed hold release returns the DNA request to the caller | Major | No |
| 6 | Blocked payment resets the live transaction count | Major | Yes |
| 7 | Released hold is recorded as Active on the Unknown flow | Major | No |
| 8 | Existing payment success returns a null `CXCPaymentID` | Minor | No |
| 9 | Unknown token SMS leaves out the amount | Minor | No |
| 10 | Emails use a fixed `MessageId` | Minor | No |

## 1. Standard payment returns success when the DNA debit fails

**Problem:** for a new Standard payment, CLX accepts the payment first and DNA is debited second. If DNA reports that the debit failed, the flow only logs it. The API still returns `Error: false` and sends the “You sent money with Zelle” notification.

**Impact:** money can be sent without debiting the member.

**Evidence:** lines 2165–2300. The failure branch at line 2204 contains only an INFO log.

**Steps to reproduce**

1. Submit a new payment to a Standard token.
2. Mock CLX AddPayment as success and the DNA monetary transaction as `wasSuccessful: false`.
3. Check the API response and the notification.

**Decision needed:** should the payment be cancelled in CLX, retried in DNA, or queued for manual follow-up?

**Acceptance criteria**

- A failed debit is logged as ERROR with the payment ID and correlation ID.
- The agreed recovery action runs, and operations can see the failure.
- The response and the notification match the agreed outcome.
- Past payments with no matching DNA debit are identified.

## 2. Existing Standard payment continues after the CLX status change fails

**Problem:** when a pending payment is released to a Standard token, the flow marks it “sent” in the database and then asks CLX to change the status. If CLX refuses, the flow logs the failure and carries on to the hold release and debit steps.

**Impact:** the database shows “sent” for a payment CLX did not accept. The flow then either fails with an unhandled error, because the hold inquiry never ran, or goes on to debit the member.

**Evidence:** lines 2377–2707. The failure branch at line 2496 contains only a log. The RealTime flow handles the same failure by updating the payment and returning an error (lines 1712–1789).

**Steps to reproduce**

1. Submit with `ExistingPayment: true` and a valid `CXCPaymentID` for a Standard token.
2. Mock CLX ChangePaymentStatus as failed.
3. Check the DNA calls, the payment status and the live count.

**Acceptance criteria**

- No hold release or debit is attempted after CLX refuses the change.
- The payment record shows the failure and its reason.
- The live count is reset and an error response is returned.

## 3. Payment is allowed when the EFMS fraud check fails

**Problem:** the fraud decision defaults to “allow” when EFMS returns no decision. This covers timeouts and connection errors. It also covers HTTP errors up to 504, which the request treats as successful.

**Impact:** payments go out without a fraud decision, and nothing in the logs shows it as an error.

**Evidence:** lines 382–417. The default is set at line 409.

**Steps to reproduce**

1. Submit a new payment with an `EFMSContent.TransactionId`, and mock a CLX response that includes a risk score.
2. Mock EFMS as HTTP 500, then as a timeout.
3. Confirm the payment proceeds in both cases.

**Decision needed:** the fraud or risk owner should choose between allowing, declining and holding for review when EFMS is unavailable. The current behaviour may be intentional.

**Acceptance criteria**

- EFMS failures follow the agreed policy.
- Each failure is logged as ERROR, separately from a real “allow”.
- The stored risk record shows that no decision was received.

## 4. Debit card rejection never runs

**Problem:** `IsDebitCard` is stored as the text “true” or “false” but compared with the boolean `true`. DataWeave treats these as different, so every RealTime payment takes the normal path.

**Impact:** payments to tokens at organizations `VSA`, `MSC` and `VS1` are processed instead of returning `system-error`.

**Evidence:** set at line 414, compared at line 683. The unused branch starts at line 687.

**Steps to reproduce**

1. Mock recipient validation with an active RealTime token that belongs to `VSA`.
2. Submit a payment and check whether the rejection branch runs.

**Decision needed:** should these payments be rejected? If they work today, correcting the comparison would start blocking them. In that case, remove the unused branch instead.

**Acceptance criteria**

- The behaviour for debit card organizations is confirmed with the business.
- The code matches that decision, with a test for each organization ID.

## 5. Failed hold release returns the DNA request to the caller

**Problem:** on the RealTime flow, when CLX rejects a payment, the flow releases the DNA hold. It handles a successful release and a post-date error. Any other release failure matches no branch.

**Impact:** the member’s funds may stay on hold, the live count is not reset, and the caller receives the internal DNA request, including the account number. The failure notification is also skipped, because the payload has no `Error` field.

**Evidence:** lines 1393–1555. The choice at line 1401 has no `otherwise`.

**Steps to reproduce**

1. Submit a new RealTime payment and mock the hold as placed.
2. Mock CLX AddPayment as failed.
3. Mock the hold release as failed with an error other than post date.
4. Check the response body and the live count.

**Acceptance criteria**

- The caller receives the standard SubmitPmt error response.
- The live count is reset and the member is notified.
- The unreleased hold is logged as ERROR with the payment ID and hold sequence number.

## 6. Blocked payment resets the live transaction count

**Problem:** when the live transaction count blocks a payment, the flow resets that count before returning the error.

**Impact:** a second attempt could clear the protection while the first payment is still running, so a third attempt may be accepted.

**Evidence:** lines 1031–1033.

**Steps to reproduce**

1. Start a payment and delay a downstream response.
2. Submit a second payment for the same member, and confirm it is blocked.
3. Submit a third payment while the first is still running.

**Decision needed:** is the reset a deliberate way to clear counts left behind by failed requests? Unexpected errors skip the reset today, so removing it alone could lock members out.

**Acceptance criteria**

- A blocked request does not clear another request’s live count.
- A count left behind by a failed request is still cleared, by error cleanup or by expiry.

## 7. Released hold is recorded as Active on the Unknown flow

**Problem:** when CLX rejects a payment to an unknown recipient, the flow requests a hold release in DNA and then records the hold as “Active”. It does this without checking whether the release worked. The RealTime flow records “Inactive” after a successful release.

**Impact:** the P2P database and DNA disagree about the hold. This flow also does not retry on a post-date error, so some holds may not be released.

**Evidence:** lines 3273–3298, with the status at line 3282. Compare with lines 1443 and 1505.

**Steps to reproduce**

1. Submit a payment to an unknown token and mock CLX AddPayment as failed.
2. Mock the hold release as successful.
3. Check the `HoldStatus` sent to `UpdatePaymentHold`.

**Acceptance criteria**

- A successful release is recorded as “Inactive”.
- A failed release stays “Active” and is logged as ERROR.
- A post-date error is retried, as on the RealTime flow.

## 8. Existing payment success returns a null CXCPaymentID

**Problem:** the success responses for existing RealTime and Standard payments read `PaymentInsertRes.CXCPaymentID`. That variable is only set when a new payment is inserted.

**Impact:** API callers get a null payment ID. The token status notification is unaffected because it ignores the response.

**Evidence:** the responses built at lines 1682 and 2800.

**Steps to reproduce**

1. Submit with `ExistingPayment: true` and a valid `CXCPaymentID`.
2. Mock every downstream call as success.
3. Check `CXCPaymentID` in the response.

**Acceptance criteria**

- The response returns the payment ID that was submitted.
- New payment responses are unchanged.

## 9. Unknown token SMS leaves out the amount

**Problem:** the SMS for a payment to an unknown recipient never includes the amount, and a space is missing after the recipient’s name. A member would see “...to Janein the amount of has been received”.

**Impact:** members receive a confusing message about their money. Two Standard flow messages also have missing spaces.

**Evidence:** `SMSBody` in the Unknown flow, just before the Twilio call at line 3207. For the Standard flow, see the text before lines 2266 and 2796.

**Steps to reproduce**

1. Submit a payment to an unknown token for a member with no email address in DNA.
2. Read the SMS body sent to Twilio.

**Acceptance criteria**

- The SMS includes the amount and correct spacing.
- The wording of all four SubmitPmt messages is approved by the business.

## 10. Emails use a fixed MessageId

**Problem:** the existing Standard payment email always sends the same `MessageId`. The other three SubmitPmt emails generate a new one with `uuid()`.

**Impact:** if the email service uses `MessageId` to detect duplicates or trace messages, emails could be dropped or hard to find. Check this with the email service owner.

**Evidence:** line 2770. The same value appears 26 times across 14 files in the project, so this is wider than SubmitPmt.

**Steps to reproduce**

1. Trigger two existing Standard payment emails.
2. Compare the `MessageId` in the two requests.

**Acceptance criteria**

- Every email request has a unique `MessageId`.
- The fix covers all 26 places, or the ticket is split by API.


## To confirm before drafting a ticket

**Hold release may be sent twice on the existing Standard flow.** The check at line 2509 records the hold as released when DNA returns an error message. When DNA returns none, it sends a second release dated the next day. The check may be reversed, or it may be a deliberate workaround. A sample DNA response is needed to tell.
