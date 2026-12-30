%dw 2.0
output application/json
// The only place that builds the SubmitPmt response. Today there are 20 copies.
// vars.outcome holds the fields that differ from one result to another.
var request = vars.requestPayload
---
{
	IsCustomerService: request.IsCustomerService,
	ActorId: request.ActorId,
	SessionId: request.SessionId,
	AlkUserId: request.AlkUserId,
	AccountNo: request.AccountNo,
	FirstName: request.FirstName,
	LastName: request.LastName,
	RecipientToken: request.RecipientToken,
	RecipientFirstName: request.RecipientFirstName,
	RecipientLastName: request.RecipientLastName,
	Amount: request.Amount
} ++ vars.outcome
