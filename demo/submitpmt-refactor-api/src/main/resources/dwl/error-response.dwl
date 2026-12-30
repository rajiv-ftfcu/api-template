%dw 2.0
output application/json
// Unexpected errors. Both shapes exist today, so both are kept:
// the full one, and a short one once an FTCXC call has replaced the request attributes.
---
if ((attributes.requestUri default "") contains "/SubmitPmt") {
	IsCustomerService: vars.requestPayload.IsCustomerService,
	ActorId: vars.requestPayload.ActorId,
	SessionId: vars.requestPayload.SessionId,
	AlkUserId: vars.requestPayload.AlkUserId,
	AccountNo: vars.requestPayload.AccountNo,
	FirstName: vars.requestPayload.FirstName,
	LastName: vars.requestPayload.LastName,
	RecipientToken: vars.requestPayload.RecipientToken,
	RecipientFirstName: vars.requestPayload.RecipientFirstName,
	RecipientLastName: vars.requestPayload.RecipientLastName,
	Amount: vars.requestPayload.Amount,
	ErrorCode: error.detailedDescription,
	Error: true,
	CXCPaymentID: if (vars.isExisting default false) vars.payment.CXCPaymentID else null,
	AcceptanceMode: vars.recipient.acceptanceMode,
	TokenType: vars.tokenType
}
else {
	statusMessage: error.description,
	statusCode: 500,
	requestId: vars.requestId default correlationId
}
