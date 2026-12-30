%dw 2.0
output application/java
// The member's preferred contact: the ATTN line first, or else the first line
var lines = payload.responses.responseBase
	flatMap $.ElectronicAddresses.PersOrgElectronicAddress
	filter ($.AddressUseCode == "EML1")
	flatMap $.ElectronicAddressLines.PersOrgElectronicAddressLine
---
(lines filter ($.AddressLineTypeCode == "ATTN"))[0].AddressLineText default (lines[0].AddressLineText default "")
