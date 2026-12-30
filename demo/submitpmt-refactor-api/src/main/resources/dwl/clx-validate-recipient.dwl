%dw 2.0
output application/xml skipNullOn = "everywhere"
ns soapenv http://schemas.xmlsoap.org/soap/envelope/
ns rel http://clearxchange.com/release4_0
ns ns0 http://clearxchange.com/release4_0
ns ns1 http://www.w3.org/2000/09/xmldsig#
ns xenc http://www.w3.org/2001/04/xmlenc#
// Difference kept: the duplicate path sends an empty last name, the normal path leaves it out
fun lastName(name) = if (vars.isDuplicate or !isEmpty(name)) name else null
---
soapenv#Envelope @("xmlns:rel": rel): {
	soapenv#Header: {},
	soapenv#Body: {
		'ns0:ValidateRecipientRequest4.6' @("xmlns:ns0": ns0, "xmlns:xenc": xenc, "xmlns:ns1": ns1): {
			'ns0:request-context': {
				'ns0:actor': {
					'ns0:organization-id': p('clx.org'),
					'ns0:is-customer-service': vars.requestPayload.IsCustomerService,
					'ns0:actor-id': vars.requestPayload.AlkUserId
				},
				'ns0:request-id': uuid()
			},
			'ns0:activity-type': "pre-payment",
			'ns0:directory-reference-number': vars.paymentId,
			'ns0:originator': {
				'ns0:originator-entity-known-as': {
					'ns0:first-or-business-name': vars.requestPayload.FirstName,
					'ns0:last-name': lastName(vars.requestPayload.LastName)
				},
				'ns0:originator-entity-located-by': {
					'ns0:id': vars.customerId,
					'ns0:belongs-to': p('clx.org')
				},
				'ns0:originator-type': "person"
			},
			'ns0:target': {
				'ns0:target-entity-known-as': {
					'ns0:first-or-business-name': vars.requestPayload.RecipientFirstName,
					'ns0:last-name': lastName(vars.requestPayload.RecipientLastName)
				},
				'ns0:target-entity-located-by': {
					'ns0:target-identifier': {
						'ns0:identifier': vars.requestPayload.RecipientToken,
						'ns0:located-by-qr-code': vars.requestPayload.QrCodeTx
					}
				}
			},
			'ns0:type-of-evaluation': "1000001"
		}
	}
}
