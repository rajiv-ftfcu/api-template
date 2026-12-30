%dw 2.0
output application/json
// DNA core banking through the Utility API, plus the post date lookup.
// The shapes (object or array) are the ones p2pSubmitPmt.xml reads. Compare with a real DNA response.
var s = vars.route.scenario
var op = vars.route.operation
var body = payload.requests.requestBase
---
if (vars.route.system == "DNA-DB") { OUT_CURSOR: [{ POSTDATE: now() as String {format: "yyyy-MM-dd"} }] }
else if (vars.route.httpStatus != 200) { Message: "Stub: DNA rejected the request" }
else if (op == "PlaceHold") { responses: { responseBase:
	if (s == "HOLD_FAILS") {
		wasSuccessful: "false",
		errors: { Error: { ErrorMessage: "Stub: insufficient funds" } }
	}
	else { wasSuccessful: "true", sequenceNumber: 77 }
} }
else if (op == "ReleaseHold") { responses: { responseBase: [
	if (s == "POST_DATE") {
		wasSuccessful: false,
		errors: { error: [{ errorMessage: "Hold effective date must be equal to the system post date." }] }
	}
	else { wasSuccessful: true, sequenceNumber: 77 }
] } }
else if (op == "DNAAccountHoldsInquiry") { responses: { responseBase: [{
	accountNumber: body.accountNumber,
	accountHolds: [{ accountHold: {
		amount: 25.00,
		holdCode: "P2PH",
		holdSequenceNumber: 77,
		// p2pSubmitPmt.xml fails if this date is filled in. See "Things to check" in demo/README.md
		(effectiveDate: now() as String {format: "yyyy-MM-dd'T'HH:mm:ss"}) if (s contains "HOLD_DATE")
	} }]
}] } }
else if (op == "DNAMonetaryTransaction") { responses: { responseBase:
	if (s == "STANDARD_DEBIT_FAILS") [{
		wasSuccessful: false,
		errors: { error: [{ rtxnExceptionMessage: "Stub: insufficient funds" }] }
	}]
	else [{ wasSuccessful: true, rtxnNumber: 5001 }, { wasSuccessful: true, rtxnNumber: 5002 }]
} }
else { responses: { responseBase: [{
	personNumber: body.personNumber,
	Addresses: { PersOrgAddress: [{
		AddressUseCode: "PRI",
		AddressLines: { PersOrgAddressLine: [{ AddressLineNumber: 1, AddressLineText: "1 Demo Street" }] },
		CityName: "Demo City", StateCode: "OR", CountryCode: "US", ZipCode: "00000"
	}] },
	ElectronicAddresses: { PersOrgElectronicAddress: [{
		AddressUseCode: "EML1",
		ElectronicAddressLines: { PersOrgElectronicAddressLine: [{
			AddressLineTypeCode: "ATTN",
			AddressLineText: if (s contains "SMS") "5555550100" else "demo-member@example.com"
		}] }
	}] }
}] } }
