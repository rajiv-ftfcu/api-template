%dw 2.0
output application/json
// Existing Standard payment: release the hold DNA found for this amount.
// Kept as today: this fails if DNA returns effectiveDate. See RUNBOOK.md, "Check with real data".
var account = vars.foundHold.responses.responseBase[0]
var match = (account.accountHolds.accountHold filter ($.amount == vars.payment.Amount as Number))[0]
---
{
	accountNumber: account.accountNumber as String,
	holdType: match.holdCode as String,
	date:
		if (account.accountHolds[0].accountHold.effectiveDate default now() > now()) account.accountHolds[0].accountHold.effectiveDate
		else now() as String {format: "yyyy-MM-dd'T'HH:mm:ss"},
	sequenceNumber: match.holdSequenceNumber as String
}
