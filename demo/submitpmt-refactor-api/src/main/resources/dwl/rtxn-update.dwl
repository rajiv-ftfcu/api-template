%dw 2.0
output application/json
// Saves the DNA transaction number on the payment
---
{
	CXCPaymentId: if (vars.isExisting) vars.payment.CXCPaymentID else vars.paymentId,
	Amount: 0.0,
	TransactionType: "DEBIT",
	RTXNNumber: vars.debit.responses.responseBase.rtxnNumber[0] default "",
	InitiationTime: (now() as String {format: "yyyy-MM-dd'T'HH:mm:ss", timezone: "UTC"}) ++ "Z",
	Status: "P2P",
	Expedited: false,
	ProductType: "P2P"
}
