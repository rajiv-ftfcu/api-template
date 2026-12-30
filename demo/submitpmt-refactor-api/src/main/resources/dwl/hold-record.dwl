%dw 2.0
output application/json
// Records the hold in FTCXC
---
{
	CXCPaymentID: vars.payment.CXCPaymentID,
	HoldSequenceNo: vars.holdRecord.sequenceNumber,
	HoldStatus: vars.holdRecord.status,
	HoldType: p('submitpmt.holdType'),
	TransactionType: "DEBIT"
}
