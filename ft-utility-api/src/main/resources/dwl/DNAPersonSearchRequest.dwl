%dw 2.0
output application/xml skipNullOn="everywhere"

fun booleantoYN(val)= val
//if (!isEmpty(val)) (if ( upper(val) ~= 'TRUE') 'Y' else 'N') else val

ns soapenv http://schemas.xmlsoap.org/soap/envelope/
ns cor http://www.opensolutions.com/CoreApi
ns arr http://schemas.microsoft.com/2003/10/Serialization/Arrays
ns open http://schemas.datacontract.org/2004/07/OpenSolutions.CoreApiService.Services.Application
ns i http://www.w3.org/2001/XMLSchema-instance
//ns ns1 http://schemas.datacontract.org/2004/07/OpenSolutions.CoreApiService.Services.Messages
---
soapenv#Envelope @("xmlns:cor": cor, "xmlns:arr": arr, "xmlns:open": open): {
	soapenv#Header: {
	},
	soapenv#Body: {
		SubmitRequest @("xmlns": cor): {
			'input' @("xmlns:i": i): {
				Input: {
					Requests: {
						RequestBase @("i:type": "PersonSearchRequest"): {
									
									TaxId: vars.varPayloadReq.taxId,
									FirstName: vars.varPayloadReq.firstName,
									LastName: vars.varPayloadReq.lastName,
									IsExcludeAddresses: booleantoYN(vars.varPayloadReq.isExcludeAddresses),
									IsExcludeElectronicAddresses: booleantoYN(vars.varPayloadReq.isExcludeElectronicAddresses),
									IsExcludePhones: booleantoYN(vars.varPayloadReq.isExcludePhones),
									IsIncludeRelatedOrganizations: booleantoYN(vars.varPayloadReq.isIncludeRelatedOrganizations),
									IsSoundex: booleantoYN(vars.varPayloadReq.isSoundex),
									MaxRows: vars.varPayloadReq.maxRows,
									MemberNumber: vars.varPayloadReq.memberNumber,
									(OrganizationRelationship: {
										IsOrganizationSoundex: booleantoYN(vars.varPayloadReq.organizationRelationship.isOrganizationSoundex),
										OrganizationName: vars.varPayloadReq.organizationRelationship.organizationName,
										OrganizationNumber: vars.varPayloadReq.organizationRelationship.organizationNumber
									}) if (!isEmpty ((vars.varPayloadReq.organizationRelationship.. default []) filter (!isEmpty($)) ) ),
									PersonNumber: vars.varPayloadReq.personNumber,
									(Phone: {
										AreaCode: vars.varPayloadReq.phone.areaCode,
										Exchange: vars.varPayloadReq.phone.exchange,
										Number: vars.varPayloadReq.phone.number,
									}) if (!isEmpty ((vars.varPayloadReq.phone.. default []) filter (!isEmpty($)) ) )			
						}
					},
					UserAuthentication: {
						ApplID: payload.ApplID,
						AuthorizationType: payload.AuthorizationType,
						NetworkNodeName: payload.NetworkNodeName,
						Password: write(vars.whoisResp, "application/xml") as CData
					}
				},
				ShouldCommitOrRollback: false
			}
		}
	}
}
