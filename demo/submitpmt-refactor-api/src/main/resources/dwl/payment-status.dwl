%dw 2.0
output application/json
// Marks a stored payment as sent
var r = vars.recipient
---
{
	CXCPaymentID: vars.requestPayload.CXCPaymentID,
	Status: "sent",
	RecipientPaymentProfileId: if (r.hasProfile) r.profileId else null,
	RecipientToken: vars.requestPayload.RecipientToken,
	DeliveryTime: now() as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"},
	TransactionType: "DEBIT",
	RecipientOrgId: r.orgId,
	Expedited:
		if (vars.tokenType == "RealTime") "true"
		else if (r.hasProfile) r.expedited
		else ""
}
