%dw 2.0
output application/xml
ns soapenv http://schemas.xmlsoap.org/soap/envelope/
ns rel http://clearxchange.com/release4_0
ns ns0 http://clearxchange.com/release4_0
ns ns1 http://www.w3.org/2000/09/xmldsig#
ns xenc http://www.w3.org/2001/04/xmlenc#
// One builder for the 3 copies. The recipient type decides the differences.
var request = vars.requestPayload
var payment = vars.payment
var isRealTime = vars.tokenType == "RealTime"
var isUnknown = vars.tokenType == "Unknown"
var hasAddress = payment.SenderCity != null and (vars.tokenType != "Standard" or payment.SenderCity != "")
---
soapenv#Envelope @("xmlns:rel": rel): {
	soapenv#Header: {},
	soapenv#Body: {
		'ns0:AddPaymentRequest4.5' @("xmlns:ns0": ns0, "xmlns:xenc": xenc, "xmlns:ns1": ns1): {
			'ns0:request-context': {
				'ns0:actor': {
					'ns0:organization-id': p('clx.org'),
					'ns0:is-customer-service': request.IsCustomerService,
					'ns0:actor-id': request.AlkUserId
				},
				'ns0:request-id': uuid()
			},
			'ns0:payment': {
				'ns0:payment-id': vars.paymentId,
				'ns0:amount' @(currency: "USD"): payment.Amount as String,
				'ns0:initiation-time': (payment.InitiationTime as DateTime) as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"},
				'ns0:sender': {
					'ns0:organization-id': p('submitpmt.senderOrgId'),
					'ns0:sender-id': payment.SenderId default "",
					'ns0:name': (request.FirstName default "") ++ " " ++ (request.LastName default ""),
					'ns0:sender-type': "person",
					('ns0:address': {
						'ns0:line1': payment.SenderAddress1 default "",
						('ns0:line2': payment.SenderAddress2 default "") if (isRealTime or !isEmpty(payment.SenderAddress2)),
						'ns0:city': payment.SenderCity default "",
						'ns0:state-or-subdivision-code': payment.SenderState default "",
						'ns0:zip': payment.SenderZip default "",
						'ns0:country-code': payment.SenderCountry default ""
					}) if (hasAddress)
				},
				'ns0:product-type': "p2p",
				'ns0:memo': request.Memo default "",
				'ns0:remittance': null,
				('ns0:payment-request-id': payment.PaymentRequestId) if (!isEmpty(payment.PaymentRequestId)),
				'ns0:real-time': if (isRealTime) "true" else "false",
				('ns0:to-unknown-recipient': {
					'ns0:token': request.RecipientToken,
					'ns0:recipient-first-name': request.RecipientFirstName,
					('ns0:recipient-last-name': request.RecipientLastName) if (!isEmpty(request.RecipientLastName))
				}) if (isUnknown),
				('ns0:to-known-recipient': {
					'ns0:recipient-payment-profile-id': vars.recipient.profileId,
					'ns0:recipient-organization-id': vars.recipient.orgId,
					'ns0:status': if (payment.Status == "sent") { "ns0:sent": null } else null,
					'ns0:contributed-data': "true"
				}) if (!isUnknown)
			}
		}
	}
}
