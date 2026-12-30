%dw 2.0
output application/json
// One builder for the 5 copies of this request. vars.saveAs says which case it is:
// SENT, PENDING, DUPLICATE or DECLINED. All the differences between the copies are in this file.
var request = vars.requestPayload
var r = vars.recipient
var saveAs = vars.saveAs
var isPending = saveAs == "PENDING"
var isFailed = saveAs == "DUPLICATE" or saveAs == "DECLINED"
var defaults = saveAs match {
	case "PENDING" -> { firstName: request.RecipientFirstName, lastName: request.RecipientLastName, profileId: "" }
	// Kept as today: a declined payment uses the first name as the last name
	case "DECLINED" -> { firstName: request.RecipientFirstName, lastName: request.RecipientFirstName, profileId: null }
	else -> { firstName: "", lastName: "", profileId: "" }
}
var address = (vars.person.responses.responseBase[0].Addresses.PersOrgAddress filter ($.AddressUseCode == "PRI"))[0]
fun line(number) = (address.AddressLines.PersOrgAddressLine filter ($.AddressLineNumber == number))[0].AddressLineText default ""
---
{
	CXCPaymentID: vars.paymentId,
	Amount: if (isPending) request.Amount else request.Amount default "",
	InitiationTime: (now() as String {format: "yyyy-MM-dd'T'HH:mm:ss", timezone: "UTC"}) ++ "Z",
	ProductType: "p2p",
	Memo: request.Memo default "",
	Status: if (isFailed) "failed" else if (isPending) "pending" else "sent",
	(FailureReasonCode: "other") if (isFailed),
	(FailureReasonDescription: vars.outcome.ErrorCode default vars.outcome.Errorcode) if (isFailed),
	(DeclineMemo: "") if (isPending),
	RecipientToken: request.RecipientToken default "",
	RecipientFirstName: r.firstName default (r.businessName default defaults.firstName),
	RecipientLastName: r.lastName default defaults.lastName,
	RecipientPaymentProfileId: r.profileId default (r.businessProfileId default defaults.profileId),
	RecipientOrganizationId: r.orgId default "",
	PaymentRequestId: request.PaymentRequestID default (if (isFailed) "" else null),
	Expedited: if (isPending) false else r.expedited default "false",
	(DeliveryTime: "") if (isPending),
	ALKMemberId: request.AlkUserId default "",
	SenderAccountNo: request.AccountNo,
	SenderId: request.ActorId default "",
	SenderOrgId: p('submitpmt.senderOrgId'),
	SenderName:
		if (isPending) request.FirstName ++ " " ++ request.LastName
		else ([request.FirstName, request.LastName] filter (!isEmpty($))) joinBy " ",
	(if (isPending) {
		SenderAddress1: line(1),
		SenderAddress2: line(2),
		SenderCity: address.CityName default "",
		SenderState: address.StateCode default "",
		SenderCountry: address.CountryCode default "",
		SenderZip: address.ZipCode default ""
	} else {}),
	TransactionType: "DEBIT",
	Channel: request.EFMSContent.Channel default ""
}
