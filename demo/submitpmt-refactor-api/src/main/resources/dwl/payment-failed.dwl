%dw 2.0
output application/json
// Marks a payment as failed. The reason comes from CLX, or from DNA when the hold failed.
var payment = vars.payment
var dnaReason = vars.hold.responses.responseBase.errors.Error.ErrorMessage default ""
---
{
	Id: payment.Id as String,
	CXCPaymentID: payment.CXCPaymentID,
	Amount: payment.Amount as String,
	InitiationTime: payment.InitiationTime,
	ProductType: payment.ProductType,
	Memo: payment.Memo default "",
	Status: vars.clxResult.status default "Failed",
	FailureReasonCode: vars.clxResult.code default dnaReason,
	ACHReturnCode: payment.ACHReturnCode default "",
	FailureReasonDescription: vars.clxResult.description default dnaReason,
	RecipientToken: payment.RecipientToken,
	RecipientFirstName: payment.RecipientFirstName,
	RecipientLastName: payment.RecipientLastName,
	RecipientPaymentProfileId: payment.RecipientPaymentProfileId,
	RecipientOrganizationId: payment.RecipientOrganizationId,
	PaymentRequestId: payment.PaymentRequestId default "",
	Expedited: payment.Expedited as String,
	(DeliveryTime: payment.DeliveryTime default "") if (!vars.isExisting),
	ALKMemberId: if (vars.isExisting) vars.requestPayload.AlkUserId else payment.ALKMemberId,
	SenderAccountNo: payment.SenderAccountNo,
	SenderId: payment.SenderId,
	SenderOrgId: payment.SenderOrgId,
	SenderName: payment.SenderName,
	TransactionType: payment.TransactionType
}
