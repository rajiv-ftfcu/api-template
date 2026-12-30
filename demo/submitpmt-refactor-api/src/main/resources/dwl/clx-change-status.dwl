%dw 2.0
output application/xml skipNullOn = "everywhere"
ns soapenv http://schemas.xmlsoap.org/soap/envelope/
ns rel http://clearxchange.com/release4_0
ns ns0 http://clearxchange.com/release4_0
ns ns1 http://www.w3.org/2000/09/xmldsig#
ns xenc http://www.w3.org/2001/04/xmlenc#
---
soapenv#Envelope @("xmlns:rel": rel): {
	soapenv#Header: {},
	soapenv#Body: {
		'ns0:ChangePaymentStatusRequest4.6' @("xmlns:ns0": ns0, "xmlns:xenc": xenc, "xmlns:ns1": ns1): {
			'ns0:request-context': {
				'ns0:actor': {
					'ns0:organization-id': p('clx.org'),
					'ns0:is-customer-service': true,
					'ns0:actor-id': vars.payment.SenderId
				},
				'ns0:request-id': uuid()
			},
			'ns0:payment-id': vars.payment.CXCPaymentID,
			'ns0:sent': {
				'ns0:recipient-payment-profile-id': vars.recipient.profileId,
				'ns0:recipient-organization-id': vars.recipient.orgId,
				'ns0:real-time': vars.tokenType == "RealTime"
			}
		}
	}
}
