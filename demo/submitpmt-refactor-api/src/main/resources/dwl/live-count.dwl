%dw 2.0
output application/json
// Checks the live count and duplicates, or resets the count
---
{
	ALKMemberId: vars.requestPayload.AlkUserId,
	ResetTransactionCount: if (vars.operation contains "ResetCount") "true" else "false",
	Memo: vars.requestPayload.Memo,
	Amount: vars.requestPayload.Amount,
	RecipientToken: vars.requestPayload.RecipientToken,
	SenderAccountNo: vars.requestPayload.AccountNo,
	TransactionType: "DEBIT",
	EFMSTransactionId: vars.requestPayload.EFMSContent.TransactionId
}
