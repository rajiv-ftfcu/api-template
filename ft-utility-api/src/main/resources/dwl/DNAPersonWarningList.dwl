%dw 2.0
output application/xml skipNullOn="everywhere"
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
						RequestBase @("i:type": "PersonWarningListRequest"): {
									PersonNumber: vars.varPayloadReq.PersonNbr
															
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
