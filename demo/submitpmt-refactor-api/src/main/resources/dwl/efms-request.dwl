%dw 2.0
output application/json
var request = vars.requestPayload
var token = request.RecipientToken
fun risk(name) = (vars.recipient.riskScores filter ($.key == name))[0].value
---
{
	accountNumber: request.AccountNo,
	activityType: "PAYMENT_P2P",
	activityName: "P2P_SEND_MONEY",
	amount: {
		origAmt: request.Amount,
		normalizedOrigAmt: request.Amount,
		origCurCd: "USD"
	},
	baseTransaction: {
		oLBUserId: request.EFMSContent.OLBUserId,
		trnNormalizedDtTime: now() as String {format: "yyyy-MM-dd'T'HH:mm:ss"},
		transactionKey: request.EFMSContent.TransactionId,
		eventId: (now() as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"})
			replace /[^0-9a-zA-Z]/ with "" ++ (request.EFMSContent.TransactionId default ""),
		QRcodeInitiated: request.QrCodeTx,
		zelleReadyContacts: request.ZelleReadyContacts
	},
	channel: request.EFMSContent.Channel,
	personNumber: request.PersonNumber default "",
	memberNumber: request.MemberIdentificationNumber default "",
	zelleRiskIndicators: {
		zfcflag: risk("zfc_flag"),
		daysSinceProfileUpdate: risk("days_since_profile_update"),
		tokenTenure: risk("token_tenure"),
		rcombDsncFirstPay: risk("rcomb_dsnc_first_pay")
	},
	taxId: request.EFMSContent.TaxId,
	pin: request.EFMSContent.Pin,
	token: {
		tokenType:
			if (isEmpty(token)) null
			else if (token contains "@") "email"
			else if (sizeOf(token match /^[0-9]+$/) > 0) "phone"
			else "zelletag",
		recipientToken: token,
		requestorToken: request.AccountNo
	},
	source: "P2P"
}
