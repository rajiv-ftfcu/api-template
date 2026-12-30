%dw 2.0
output application/json
var account = vars.foundHold.responses.responseBase[0]
var first = account.accountHolds.accountHold[0]
---
{
	accountNumber: account.accountNumber as String,
	holdType: first.holdCode,
	date: (now() + |P1D|) as String {format: "yyyy-MM-dd'T'HH:mm:ss"},
	sequenceNumber: first.holdSequenceNumber as String
}
